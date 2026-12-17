#!/usr/bin/env bash

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
K6_SCRIPT="$PROJECT_ROOT/src/main/k6/mtls-scenarios.js"
TEST_PROPERTIES="$PROJECT_ROOT/src/test/resources/application.properties"
CERT_DIR="$PROJECT_ROOT/src/test/resources/certs"
CA_CERT="$CERT_DIR/ca_cert.pem"
BASE_URL="${K6_BASE_URL:-https://localhost:8443}"
LOAD_VUS="${K6_VUS:-8}"
LOAD_DURATION="${K6_DURATION:-30s}"
HTTP_P95_MS="${K6_HTTP_P95_MS:-1000}"
MODE="${1:-all}"

usage() {
  cat <<'EOF'
Usage: run-k6.sh [smoke|load|all]

Environment:
  K6_BASE_URL       Target base URL (default: https://localhost:8443)
  K6_VUS            Virtual users for load tests (default: 8)
  K6_DURATION       Load-test duration (default: 30s)
  K6_HTTP_P95_MS    p95 limit for HTTP and TLS handshake (default: 1000)
EOF
}

if [[ "$MODE" == "-h" || "$MODE" == "--help" ]]; then
  usage
  exit 0
fi

if [[ "$MODE" != "smoke" && "$MODE" != "load" && "$MODE" != "all" ]]; then
  usage >&2
  exit 2
fi

if ! command -v k6 >/dev/null 2>&1; then
  echo "Error: k6 is required. Install the latest release from https://grafana.com/docs/k6/latest/set-up/install-k6/." >&2
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "Error: openssl is required to convert the sample PKCS#12 client certificates." >&2
  exit 1
fi

if [[ ! -f "$K6_SCRIPT" || ! -f "$TEST_PROPERTIES" || ! -f "$CA_CERT" ]]; then
  echo "Error: expected k6 script, test properties, or CA certificate is missing." >&2
  exit 1
fi

K6_VERSION_OUTPUT="$(k6 version)"
GO_VERSION="$(printf '%s\n' "$K6_VERSION_OUTPUT" | grep -Eo 'go[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1 | sed 's/^go//')"
if [[ -z "$GO_VERSION" ]]; then
  echo "Error: unable to determine the Go version embedded in k6." >&2
  exit 1
fi

GO_MAJOR="${GO_VERSION%%.*}"
GO_MINOR="${GO_VERSION#*.}"
GO_MINOR="${GO_MINOR%%.*}"
if (( GO_MAJOR < 1 || (GO_MAJOR == 1 && GO_MINOR < 24) )); then
  echo "Error: k6 must be built with Go 1.24 or newer to support X25519MLKEM768 (found Go $GO_VERSION)." >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/k6-mtls.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

REPORT_DIR="$PROJECT_ROOT/target/k6-results"
mkdir -p "$REPORT_DIR"

property_value() {
  local property="$1"
  awk -v key="$property" '
    /^[[:space:]]*#/ { next }
    index($0, key "=") == 1 {
      sub(/^[^=]*=/, "")
      sub(/\r$/, "")
      print
      exit
    }
  ' "$TEST_PROPERTIES"
}

prepare_certificate() {
  local profile="$1"
  local cert_file=""
  local password_property=""
  local password_env=""
  local password=""

  case "$profile" in
    standard)
      cert_file="client_cert.p12"
      password_property="%test.client.tls.https.key-store-client-1.p12.password"
      password_env="${K6_P12_PASSWORD_CLIENT_1:-}"
      ;;
    multi-role)
      cert_file="client_multi_roles_cert.p12"
      password_property="%test.client.tls.https.key-store-client-2.p12.password"
      password_env="${K6_P12_PASSWORD_CLIENT_2:-}"
      ;;
    no-role)
      cert_file="client_no_permitted_roles_cert.p12"
      password_property="%test.client.tls.https.key-store-client-3.p12.password"
      password_env="${K6_P12_PASSWORD_CLIENT_3:-}"
      ;;
    *)
      echo "Error: unsupported certificate profile: $profile" >&2
      return 2
      ;;
  esac

  password="$password_env"
  if [[ -z "$password" ]]; then
    password="$(property_value "$password_property")"
  fi
  if [[ -z "$password" ]]; then
    echo "Error: no PKCS#12 password found for the '$profile' certificate." >&2
    echo "Set the matching K6_P12_PASSWORD_CLIENT_N environment variable." >&2
    return 1
  fi

  if [[ ! -f "$CERT_DIR/$cert_file" ]]; then
    echo "Error: client certificate not found: $CERT_DIR/$cert_file" >&2
    return 1
  fi

  CERT_PEM="$WORK_DIR/$profile-cert.pem"
  KEY_PEM="$WORK_DIR/$profile-key.pem"
  PKCS12_PASSWORD="$password" openssl pkcs12 \
    -in "$CERT_DIR/$cert_file" \
    -clcerts -nokeys -passin env:PKCS12_PASSWORD -out "$CERT_PEM"
  PKCS12_PASSWORD="$password" openssl pkcs12 \
    -in "$CERT_DIR/$cert_file" \
    -nocerts -nodes -passin env:PKCS12_PASSWORD -out "$KEY_PEM"
  unset password password_env
}

run_k6() {
  local test_mode="$1"
  local cert_profile="$2"
  local key_exchange="$3"
  local full_handshakes="$4"
  local report="$5"
  local go_debug=""
  local cert_file=""
  local key_file=""

  prepare_certificate "$cert_profile"
  cert_file="$CERT_PEM"
  key_file="$KEY_PEM"

  if [[ "$key_exchange" == "hybrid" ]]; then
    go_debug="${GODEBUG:+$GODEBUG,}x509sslcertoverrideplatform=1,tlsmlkem=1"
    echo "TLS key exchange: X25519MLKEM768 enabled (Go crypto/tls)"
  else
    go_debug="${GODEBUG:+$GODEBUG,}x509sslcertoverrideplatform=1,tlsmlkem=0"
    echo "TLS key exchange: classical baseline (X25519; tlsmlkem=0)"
  fi

  echo "Scenario: $test_mode | certificate: $cert_profile | target: $BASE_URL"
  env \
    -u K6_BASE_URL \
    -u K6_CA_CERT \
    -u K6_DURATION \
    -u K6_HTTP_P95_MS \
    -u K6_P12_PASSWORD_CLIENT_1 \
    -u K6_P12_PASSWORD_CLIENT_2 \
    -u K6_P12_PASSWORD_CLIENT_3 \
    -u K6_VUS \
    GODEBUG="$go_debug" \
    SSL_CERT_FILE="${K6_CA_CERT:-$CA_CERT}" \
    BASE_URL="$BASE_URL" \
    CERT_PROFILE="$cert_profile" \
    TEST_MODE="$test_mode" \
    KEY_EXCHANGE="$key_exchange" \
    CLIENT_CERT="$cert_file" \
    CLIENT_KEY="$key_file" \
    LOAD_VUS="$LOAD_VUS" \
    LOAD_DURATION="$LOAD_DURATION" \
    HTTP_P95_MS="$HTTP_P95_MS" \
    FULL_HANDSHAKES="$full_handshakes" \
    k6 run --summary-export "$REPORT_DIR/$report.json" "$K6_SCRIPT"
}

echo "Using $(printf '%s' "$K6_VERSION_OUTPUT" | head -n 1)"
echo "Test mode: $MODE"

case "$MODE" in
  smoke)
    run_k6 smoke standard hybrid false smoke-standard
    run_k6 smoke multi-role hybrid false smoke-multi-role
    run_k6 smoke no-role hybrid false smoke-no-role
    ;;
  load)
    run_k6 load standard hybrid true load-hybrid
    ;;
  all)
    run_k6 smoke standard hybrid false smoke-standard
    run_k6 smoke multi-role hybrid false smoke-multi-role
    run_k6 smoke no-role hybrid false smoke-no-role
    run_k6 load standard classical true load-classical
    run_k6 load standard hybrid true load-hybrid
    ;;
esac
