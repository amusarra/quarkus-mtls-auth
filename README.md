# Tutorial Project for Quarkus Mutual TLS (mTLS) Authentication POC

[![Keep a Changelog v1.1.0 badge](https://img.shields.io/badge/changelog-Keep%20a%20Changelog%20v1.1.0-%23E05735)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![code of conduct](https://img.shields.io/badge/Conduct-Contributor%20Covenant%202.1-purple.svg)](CODE_OF_CONDUCT.md)

![Build with Maven](https://github.com/amusarra/quarkus-mtls-auth/actions/workflows/build.yml/badge.svg)
![CI Docker build](https://github.com/amusarra/quarkus-mtls-auth/actions/workflows/build-image-container-and-publish.yml/badge.svg)

This tutorial project is linked to the article [Implementazione di TLS Mutual Authentication (mTLS) con Quarkus](https://bit.ly/3MQPA3v) published on Antonio Musarra Blog. To use the project properly I therefore recommend you read the article that will guide you step by step.

## Container Images

| Image                                        | Latest Tag                                                                                                                     | Repository Link                                                                   | Pull Command                                                                                                                                                                                                 |
|----------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `amusarra/quarkus-mtls-auth`        | ![Docker Image Version (latest by date)](https://img.shields.io/docker/v/amusarra/quarkus-mtls-auth?sort=date)        | [Docker Hub](https://hub.docker.com/r/amusarra/quarkus-mtls-auth)        | Pull the latest version `docker pull amusarra/quarkus-mtls-auth:latest`                                                                                                                             |

> Remember that to use the podman command, you need to replace `docker` with `podman`. Also remember that the pattern for the version of the image is `latest` or `develop`; you can replace `latest` with the desired version: `1.0.0`, `1.0.1`, or the branch name (main, develop, etc.) For example, `docker pull amusarra/quarkus-mtls-auth:develop`, referer to the develop branch of the project.

For more information about the tags available, please visit the Docker Hub repository.

## Architecture Overview

The `tls-mutual-auth` project is a Quarkus-based application designed to demonstrate the implementation of Mutual TLS (mTLS) authentication. This document provides a high-level overview of the project's architecture, key components, and their interactions.

The diagram below illustrates the main components and their relationships within the `tls-mutual-auth` project.

```mermaid
flowchart
    subgraph QuarkusApp ["Quarkus Application"]
        subgraph Security ["Security"]
            SecurityIdentityAugmentors["Security Identity Augmentors"]
            TLSRegistry["TLS Registry"]
            SecurityExceptionMapper["Security Exception Mapper"]
        end
        subgraph TSLIntegration ["TSL Integration"]
            TSLUpdater["TSL Updater"]
            TSLParser["TSL Parser"]
        end
        subgraph RESTEndpoints ["REST Endpoints"]
            ConnectionInfoResourceEndPoint["Connection Info Resource End Point"]
            UserIdResourceEndPoint["User Identity Resource End Point"]
        end
    end

    subgraph CertsManager ["Certificates Manager Tools"]
        CertsManagerScript["Certs Manager Script"]
        DeviceIdGenerator["Device ID Generator"]
    end

    subgraph ExternalResources ["External Resources"]
        TSL["Trusted Service List (TSL)"]
        ClientCert["Client Certificates"]
        ServerCert["Server Certificate"]
        CACert["CA Certificate"]
    end

    subgraph QuarkusCLI ["Quarkus CLI"]
        DevMode["Development Mode"]
    end

    QuarkusApp --> QuarkusCLI
    Security -->|handles| SecurityExceptionMapper
    SecurityIdentityAugmentors -.->|augments| Security
    RESTEndpoints -->|uses| Security
    CertsManagerScript -->|manages| ClientCert
    CertsManagerScript -->|manages|ServerCert
    CertsManagerScript -->|manages|CACert
    DeviceIdGenerator -->|creates| ClientCert
    TSLIntegration -->|updates & parses| TSL
    TSLUpdater -->|fetches| TSL
    TSLParser -->|extracts certs| TSL
```

Components and their interactions in the `tls-mutual-auth` project.

### Codebase Structure

The project is structured into several key directories and files:

- `src/main/java/`: Contains all Java source files organized by package.
- `src/main/resources/`: Includes application properties and other resources necessary for the application configuration.
- `src/test/java/`: Houses the test cases for the application.
- `src/main/docker/`: Contains Docker-related files, including Dockerfiles and configuration scripts.
- `pom.xml`: Maven configuration file that manages dependencies, plugins, and other project-specific configurations.

### Key Components

#### 1. **TLS Configuration**

The TLS settings are managed through the Quarkus framework, leveraging the `application.properties` file located in `src/main/resources/`. This file specifies the server's certificate, the required client certificate for mTLS, enforces `TLSv1.3` (`quarkus.tls.https.protocols=TLSv1.3`), and integrates with Java 25's `SunJSSE` provider to support post-quantum hybrid key exchange (`X25519MLKEM768`).

#### 2. **Resource Endpoints**

The application exposes REST endpoints defined in the `it.dontesta.quarkus.tls.auth.ws.resources.endpoint.v1` package. These endpoints provide functionalities to retrieve connection information and user identity details, demonstrating how client certificates can be used within an mTLS secured application.

#### 3. **Security Configuration**

Security settings are handled through Quarkus security extensions. The project defines custom security augmentors in the `it.dontesta.quarkus.tls.auth.ws.security.identity` package to extract roles and attributes from the client certificate. These augmentors help in enforcing security policies based on the certificate details. Additionally, HTTP security response headers (`Strict-Transport-Security`, `X-Content-Type-Options`, `X-Frame-Options`, and `Referrer-Policy`) are configured in `src/main/resources/application.properties`.

#### 4. **Certificate Management**

Scripts located in `src/main/shell/certs-manager/` assist in generating and managing certificates required for mTLS. These include scripts for creating a Certificate Authority (CA), server certificates, and client certificates with specific attributes.

#### 5. **Tests**

Unit and integration tests are located in `src/test/java/`. These tests ensure that the application behaves as expected under various scenarios, particularly focusing on the security aspects and proper handling of client certificates.

### Architectural Invariants

- **mTLS Requirement:** The application mandates mutual TLS for all interactions, ensuring that both the client and the server are authenticated using certificates.
- **Certificate Validation:** All client certificates are validated against the CA certificate configured in the server's trust store.
- **Role-Based Access Control (RBAC):** Access to specific endpoints is controlled based on roles extracted from the client certificate.

### Boundaries and Interfaces

- **REST API Boundary:** The `ConnectionInfoResourceEndPoint` class defines the boundary for the REST API. It handles incoming HTTP requests and interacts with the security layer to authenticate requests.
- **Security Layer:** Interfaces with the Quarkus security framework to implement custom logic for extracting and validating certificate attributes.
- **Certificate Management Scripts:** These scripts operate outside the Java application but are crucial for setting up and managing the TLS environment necessary for mTLS.

### Conclusion

This architecture document outlines the high-level structure and components of the `tls-mutual-auth` project. By understanding the key elements and their interactions, developers can navigate the codebase effectively and contribute to the project with a clear understanding of how mTLS is implemented and managed within a Quarkus application.

This project uses Quarkus (currently `4.0.2`), the Supersonic Subatomic Java Framework.

If you want to learn more about Quarkus, please visit its website: <https://quarkus.io/>.

## Requirement for build

To build this project successfully, you need the following requirements:

- **Java Development Kit (JDK) 25**  
  The project is compiled for Java 25 (`<maven.compiler.release>25</maven.compiler.release>`) to leverage native TLS 1.3 post-quantum hybrid key exchange (`X25519MLKEM768`). It is verified with **Amazon Corretto 25** (`Corretto-25.0.5.1.2 (build 25.0.5.1+2-LTS)`). You can use [Amazon Corretto](https://aws.amazon.com/corretto/), [Eclipse Temurin](https://adoptium.net/), or [OpenJDK](https://openjdk.org/).
- **Maven 3.9.x / 3.10.x**  
  The build is managed with Maven. You can use the included `./mvnw` wrapper (Maven Wrapper `3.3.4`), which automatically provisions Apache Maven `3.10.3` if you don't want to install Maven globally.
- **OpenSSL >= 3.0.7 (>= 3.5 for PQC verification)**  
  Certificate generation and native builds require OpenSSL version `3.0.7` or newer. To verify the post-quantum hybrid key exchange (`X25519MLKEM768`) via `openssl s_client`, OpenSSL `3.5` or newer (tested with `OpenSSL 4.1.1`) is required.  
  You can check your version with:

> Note: to build the native executable with `-Dnative` yuo need use the GraalVM distribution of Java 25, for example [GraalVM CE 25.5.5.0.3](https://www.graalvm.org/release-notes/25.5/)

  ```shell
  openssl version
  ```

  If your system does not provide a recent enough version, consider using a container image or updating your OS packages.
- **xmlstarlet >= 1.6.x**  
  Required for XML processing in some scripts.  
  You can check your version with:
  
  ```shell
  xmlstarlet --version
  ```

- **Bash >= 5**  
  Some scripts require Bash version 5 or newer.  
  You can check your version with:

  ```shell
  bash --version
  ```

- **GNU/Linux, macOS, or Windows**  
  The project is cross-platform, but for scripting and automation (certificate generation, etc.) a Unix-like environment is recommended.
- **Docker or Podman (optional)**  
  Required only if you want to build and run the container images or use native builds in containers.

## Running the application in dev mode

You can run your application in dev mode that enables live coding using:

```shell script
./mvnw compile quarkus:dev
```

> 🛎️ **_NOTE:_**  Quarkus now ships with a Dev UI, which is available in dev mode only at <http://localhost:8080/q/dev/>.

> ⚠️ **_WARNING:_**  with the current configuration of the application, it's listening only on HTTPS port 8443. You need to configure your browser to accept the self-signed certificate used by the server. The Dev UI is available at <https://localhost:8443/q/dev/>.

Out of the box (OOTB), the application is configured with the default self-signed certificates. You can find the principal certificates in the `src/main/resources/certs` directory:

1. `ca_cert.[pem,p12]`: Certificate Authority (CA) certificate;
2. `server_cert.[pem, p12]`: Server certificate.

The path of the certificates can be changed in the `application.properties` file and in particular the password of the server certificate. The default configuration is:

1. `quarkus.tls.https.key-store.p12.path=certs/server_cert.p12`
2. `quarkus.tls.https.key-store.p12.password=changeit=<ootb-generated-password>`
3. `quarkus.tls.https.trust-store.pem.certs=certs/ca_cert.pem,/tmp/tsl-it/tsl-it_bundle.pem`

With the above configuration, the application will start with the default self-signed certificates without any issues. Below is an asciinema recording of the application running in dev mode.

[![asciicast](https://asciinema.org/a/HhhnDt7VkALVnzvA.svg)](https://asciinema.org/a/HhhnDt7VkALVnzvA)

If you want to use your certificates, you need to change the configuration in the `application.properties` file and replace the certificates in the `src/main/resources/certs` directory.

If you want to generate the new certificates, you can use the following command:

1. Clean the OOTB certificates: `./mvnw exec:exec@generate-cert-clean`
2. Generate the new CA certificate: `./mvnw exec:exec@generate-ca-certificate`
3. Generate the new Server certificate: `./mvnw exec:exec@generate-server-certificate`

🛎️ The step 2 and 3, you can skip because when you run the application in dev mode, the certificates are generated automatically.

For more information about the certificates, you can refer to the article [Implementazione di TLS Mutual Authentication (mTLS) con Quarkus](https://bit.ly/3MQPA3v).

## Packaging and running the application

The application can be packaged using:

```shell script
./mvnw package
```

It produces the `quarkus-run.jar` file in the `target/quarkus-app/` directory.
Be aware that it’s not an _über-jar_ as the dependencies are copied into the `target/quarkus-app/lib/` directory.

The application is now runnable using `java -jar target/quarkus-app/quarkus-run.jar`.

If you want to build an _über-jar_, execute the following command:

```shell script
./mvnw package -Dquarkus.package.jar.type=uber-jar
```

The application, packaged as an _über-jar_, is now runnable using `java -jar target/*-runner.jar`.

## Packaging and running the application in a container

You can also package the application in a container image using:

```shell script
./mvnw package -Dquarkus.container-image.build=true
```

After the build, you can run the container using:

```shell script
podman run --rm -p 8443:8443 localhost/amusarra/tls-mutual-auth:1.0.0-SNAPSHOT
```

## Creating a native executable

In this case, to create a native executable, with the support of SSL/TLS, you need read the [Using SSL With Native Executables](https://quarkus.io/guides/native-and-ssl) guide first and then you can create a native executable.

You can create a native executable using:

```shell script
./mvnw package -Dnative
```

Or, if you don't have GraalVM installed, you can run the native executable build in a container using:

```shell script
./mvnw package -Dnative -Dquarkus.native.container-build=true
```

You can then execute your native executable with: `./target/tls-mutual-auth-1.0.0-SNAPSHOT-runner`

If you want to learn more about building native executables, please consult <https://quarkus.io/guides/maven-tooling>.

## Quickstart

If you are curious and want to see the application running immediately, you can use the pre-built container image available on Docker Hub. This allows you to test the application without building it locally.

```shell
# Pull the latest image from Docker Hub
podman pull amusarra/quarkus-mtls-auth:latest

# Run the container
podman run --rm -p 8443:8443 amusarra/quarkus-mtls-auth:latest
```

You can also use Podman, which is a drop-in replacement for Docker. Just replace `docker` with `podman` in the commands above.

The application will be available on `https://localhost:8443`.  
Remember to accept the self-signed certificate in your browser or API client.

For more details on available tags and usage, visit [Docker Hub](https://hub.docker.com/r/amusarra/quarkus-mtls-auth).

## Post-Quantum Hybrid Key Exchange (X25519MLKEM768)

The project has been upgraded to **Quarkus 4.0.2** and **Java 25** to add out-of-the-box support for **Post-Quantum Hybrid Key Exchange (`X25519MLKEM768`)** in TLS 1.3.

Because `quarkus-tls-registry` delegates TLS handshakes to the JDK `SunJSSE` provider and `src/main/resources/application.properties` enforces `quarkus.tls.https.protocols=TLSv1.3`, the server automatically advertises and prefers `X25519MLKEM768` (combining classical `X25519` ECDHE with NIST-standardized `ML-KEM-768`) without requiring application code changes. This protects mTLS traffic against "Harvest Now, Decrypt Later" (HNDL) threats while maintaining interoperability with classical TLS 1.3 clients.

Additional platform and security updates included alongside this upgrade:

- **Java 25 Target:** Updated `pom.xml` (`<maven.compiler.release>25</maven.compiler.release>`).
- **Quarkus 4.0.2 & Maven Wrapper 3.10.3:** Upgraded `quarkus.platform.version` to `4.0.2` (with `quarkus-junit` / `quarkus-junit-mockito`) and updated `./mvnw` to Maven Wrapper `3.3.4` (`Apache Maven 3.10.3`).
- **HTTP Security Headers:** Added `Strict-Transport-Security`, `X-Content-Type-Options`, `X-Frame-Options`, and `Referrer-Policy` headers in `src/main/resources/application.properties`.

For architectural context and practical guidance on migrating enterprise Java applications toward post-quantum cryptography, see Markus Eisele's article [Enterprise Java Post-Quantum Migration](https://www.the-main-thread.com/p/enterprise-java-post-quantum-migration) on *The Main Thread*.

### Verifying Post-Quantum Key Exchange Support

1. **Verify the Java 25 runtime and default TLS named groups:**

   ```shell
   java -version
   ```

   Expected output:

   ```text
   openjdk version "25.0.5.1" 2026-11-17 LTS
   OpenJDK Runtime Environment Corretto-25.0.5.1.2 (build 25.0.5.1+2-LTS)
   OpenJDK 64-Bit Server VM Corretto-25.0.5.1.2 (build 25.0.5.1+2-LTS, mixed mode, sharing)
   ```

   You can inspect the `SunJCE` / `SUN` post-quantum algorithms (`ML-KEM`, `ML-DSA`) and confirm that `X25519MLKEM768` is the top default TLS named group:

   ```shell
   java -XshowSettings:security:providers -version 2>&1 | grep -E "ML-KEM|ML-DSA|X25519"
   ```

   ```shell
   jshell --execution local - <<'EOF'
   var ctx = javax.net.ssl.SSLContext.getInstance("TLS");
   ctx.init(null, null, null);
   System.out.println(java.util.Arrays.toString(ctx.getDefaultSSLParameters().getNamedGroups()));
   /exit
   EOF
   ```

   Expected named groups output:

   ```text
   [X25519MLKEM768, x25519, secp256r1, secp384r1, secp521r1, x448, ffdhe2048, ffdhe3072, ffdhe4096, ffdhe6144, ffdhe8192]
   ```

   This is the runtime's default list of enabled/supported named groups, in preference order; it does **not** identify the group negotiated by a particular TLS connection. Likewise, `RoutingContext.request().sslSession()` exposes the TLS session, but the public `SSLSession` API does not expose the selected key-exchange group. Use handshake-level diagnostics (for example, the `openssl s_client` output below) to verify the group actually negotiated.

2. **Verify OpenSSL client support for `X25519MLKEM768` (OpenSSL >= 3.5):**

   ```shell
   openssl list -kem-algorithms | grep -i mlkem
   ```

3. **Verify live mTLS handshake negotiation with `X25519MLKEM768`:**

   Start the Quarkus application (packaged or in dev mode) with JSSE handshake logging enabled if you also want server-side trace output:

   ```shell
   java -Djavax.net.debug=ssl:handshake -jar target/quarkus-app/quarkus-run.jar
   ```

   Extract a PEM client certificate and key from the test PKCS#12 keystore (for example `src/test/resources/certs/client_cert.p12`) and connect with `openssl s_client` requesting `X25519MLKEM768`:

   ```shell
   openssl pkcs12 -in src/test/resources/certs/client_cert.p12 \
     -passin pass:ci3HK6o6/ntpgWps -nodes -nokeys -out /tmp/client_cert.pem
   openssl pkcs12 -in src/test/resources/certs/client_cert.p12 \
     -passin pass:ci3HK6o6/ntpgWps -nodes -nocerts -out /tmp/client_key.pem

   echo "Q" | openssl s_client -connect localhost:8443 -servername localhost -tls1_3 \
     -groups X25519MLKEM768 \
     -cert /tmp/client_cert.pem \
     -key /tmp/client_key.pem \
     -CAfile src/main/resources/certs/ca_cert.pem \
     -brief
   ```

   Expected client output:

   ```text
   CONNECTION ESTABLISHED
   Protocol version: TLSv1.3
   Ciphersuite: TLS_AES_256_GCM_SHA384
   ...
   Verification: OK
   Negotiated TLS1.3 group: X25519MLKEM768
   ```

   On the server side (with `-Djavax.net.debug=ssl:handshake`), the TLS handshake debug output confirms `Negotiated protocol version: TLSv1.3` and `"key_share (51)"` with `"named group": X25519MLKEM768`. Remove the temporary PEM files when done (`rm -f /tmp/client_cert.pem /tmp/client_key.pem`).

## Post-Quantum Hybrid Key Exchange Overhead & Benchmark

While switching to `X25519MLKEM768` requires no application code changes, hybrid post-quantum key exchange introduces larger `key_share` extensions during the TLS 1.3 handshake (`1,184 bytes` for the `ML-KEM-768` encapsulation key and `1,088 bytes` for the ciphertext, in addition to the 32-byte `X25519` key). Below are the commands and measured results comparing classical `X25519` against hybrid `X25519MLKEM768` on **Amazon Corretto 25** (`Corretto-25.0.5.1.2 (build 25.0.5.1+2-LTS)`), **Quarkus 4.0.2**, and **OpenSSL 4.1.1**.

> **Benchmark environment:** All benchmarks below were run on my development machine, an **Apple M1 Max with 32 GB of memory**, running **macOS 27.2.1 (build 26B131)**. Results may vary on other hardware and operating systems.

### 1. Handshake Message Size (`ClientHello` / `ServerHello`)

Ensure the application is running (for example `java -jar target/quarkus-app/quarkus-run.jar`) and the temporary client PEM files (`/tmp/client_cert.pem` and `/tmp/client_key.pem`) have been extracted as shown above. You can inspect the exact TLS 1.3 handshake message sizes with `openssl s_client -msg`:

```shell
for grp in X25519 X25519MLKEM768; do
  echo "=== GROUP: $grp ==="
  echo "Q" | openssl s_client -connect localhost:8443 -servername localhost -tls1_3 \
    -groups "$grp" \
    -cert /tmp/client_cert.pem \
    -key /tmp/client_key.pem \
    -CAfile src/main/resources/certs/ca_cert.pem \
    -msg 2>&1 | grep -E "^(>>>|<<<) TLS 1\.[023], Handshake \[length"
done
```

Measured handshake message sizes:

| Handshake Message | `X25519` (Classical) | `X25519MLKEM768` (Hybrid PQC) | Delta |
|---|---|---|---|
| `ClientHello` | `248 bytes` (`0x00f8`) | `1,432 bytes` (`0x0598`) | `+1,184 bytes` (~5.8x) |
| `ServerHello` | `122 bytes` (`0x007a`) | `1,210 bytes` (`0x04ba`) | `+1,088 bytes` (~9.9x) |
| `EncryptedExtensions` | `34 bytes` (`0x0022`) | `34 bytes` (`0x0022`) | `0 bytes` |
| `CertificateRequest` (mTLS CA list) | `16,439 bytes` (`0x4037`) | `16,439 bytes` (`0x4037`) | `0 bytes` |
| Server `Certificate` / `CertificateVerify` / `Finished` | `973` / `264` / `52 bytes` | `973` / `264` / `52 bytes` | `0 bytes` |
| Client `Certificate` / `CertificateVerify` / `Finished` | `2,247` / `264` / `52 bytes` | `2,247` / `264` / `52 bytes` | `0 bytes` |

**Key takeaways:**

- The total wire overhead is **`+2,272 bytes`** per full handshake (`+1,184 bytes` in `ClientHello` + `+1,088 bytes` in `ServerHello`).
- A `1,432-byte` `ClientHello` (plus 5-byte TLS record header and TCP/IP headers) sits close to the standard `1,500-byte` Ethernet MTU and can span two TCP segments when TCP options are present, while still completing in 1-RTT.
- In this mTLS configuration, the `CertificateRequest` message (`16,439 bytes`, driven by the Italian TSL-IT CA bundle configured in `quarkus.tls.https.trust-store.pem.certs`) dominates the overall handshake size far more than the `X25519MLKEM768` key share.

### 2. Latency and Concurrency Benchmark (200 requests, 8 workers, `--no-sessionid`)

To measure worst-case TLS handshake overhead without session resumption, run **200 HTTPS mTLS requests** across **8 concurrent workers** with `--no-sessionid` (forcing a full TLS 1.3 handshake on every request) against `/api/v1/connection-info/info`.

> 🛎️ **_NOTE (macOS):_** The built-in `/usr/bin/curl` on macOS links against LibreSSL and does not support `X25519MLKEM768`. Use a `curl` build linked against OpenSSL `>= 3.5` (for example `/opt/homebrew/opt/curl/bin/curl` with `OpenSSL/4.1.1`). Add `--noproxy "*"` if `https_proxy` is set in your shell environment.

```shell
CURL_BIN="/opt/homebrew/opt/curl/bin/curl" # or "curl" on Linux with OpenSSL >= 3.5

# Warm-up (20 requests per group)
for grp in X25519 X25519MLKEM768; do
  seq 1 20 | xargs -P 8 -I {} "$CURL_BIN" --noproxy "*" -s -o /dev/null \
    --tlsv1.3 --curves "$grp" --no-sessionid \
    --cert /tmp/client_cert.pem --key /tmp/client_key.pem \
    --cacert src/main/resources/certs/ca_cert.pem \
    https://localhost:8443/api/v1/connection-info/info
done

# Benchmark: 200 requests, 8 concurrent workers, full handshake per request (--no-sessionid)
for grp in X25519 X25519MLKEM768; do
  echo "=== BENCHMARK: $grp ==="
  OUT_FILE="/tmp/bench_${grp}.txt"
  rm -f "$OUT_FILE"
  START_NS=$(python3 -c 'import time; print(time.perf_counter_ns())')
  seq 1 200 | xargs -P 8 -I {} "$CURL_BIN" --noproxy "*" -s -o /dev/null \
    -w "%{http_code} %{time_connect} %{time_appconnect} %{time_total}\n" \
    --tlsv1.3 --curves "$grp" --no-sessionid \
    --cert /tmp/client_cert.pem --key /tmp/client_key.pem \
    --cacert src/main/resources/certs/ca_cert.pem \
    https://localhost:8443/api/v1/connection-info/info >> "$OUT_FILE"
  END_NS=$(python3 -c 'import time; print(time.perf_counter_ns())')
  python3 - "$OUT_FILE" "$START_NS" "$END_NS" <<'PY'
import sys, statistics
path, s, e = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
wall_s = (e - s) / 1e9
rows = [line.strip().split() for line in open(path) if line.strip()]
ok = [r for r in rows if r[0] == "200"]
hs_ms = [(float(r[2]) - float(r[1])) * 1000 for r in ok]
tot_ms = [float(r[3]) * 1000 for r in ok]
pct = lambda v, p: sorted(v)[min(len(v) - 1, int(round((p / 100.0) * (len(v) - 1))))]
print(f"Status 200: {len(ok)}/{len(rows)}")
print(f"Wall time: {wall_s:.3f} s | Throughput: {len(ok)/wall_s:.2f} req/s")
print(f"TLS handshake (ms) -> avg: {statistics.mean(hs_ms):.2f}, p50: {pct(hs_ms, 50):.2f}, p95: {pct(hs_ms, 95):.2f}, max: {max(hs_ms):.2f}")
print(f"Total request (ms) -> avg: {statistics.mean(tot_ms):.2f}, p50: {pct(tot_ms, 50):.2f}, p95: {pct(tot_ms, 95):.2f}, max: {max(tot_ms):.2f}")
PY
  rm -f "$OUT_FILE"
done
```

Measured local benchmark results (`200/200` HTTP `200 OK` responses, `8` concurrent workers, `--no-sessionid`):

| Metric | `X25519` (Classical) | `X25519MLKEM768` (Hybrid PQC) |
|---|---|---|
| Wall Time (200 full handshakes) | `1.390 s` | `1.532 s` |
| Throughput | `143.92 req/s` | `130.54 req/s` |
| TLS Handshake Latency (`avg` / `p50` / `p95` / `max`) | `19.31` / `18.61` / `28.68` / `35.14 ms` | `24.27` / `23.12` / `36.75` / `45.93 ms` |
| Total Request Latency (`avg` / `p50` / `p95` / `max`) | `28.52` / `28.08` / `40.34` / `45.38 ms` | `34.60` / `32.59` / `49.27` / `64.03 ms` |

**Key takeaways:**

- In this worst-case test without TLS session resumption (`--no-sessionid`, forcing a full mTLS + TLS 1.3 handshake on all 200 requests), `X25519MLKEM768` adds **`+4.51 ms` at p50** (`+4.96 ms` on average) to the TLS handshake (`23.12 ms` vs. `18.61 ms` p50), corresponding to a **`~9.3%` throughput difference** (`130.54` vs. `143.92 req/s`) and `+0.142 s` total wall time.
- In production workloads using HTTP/2 multiplexing or TLS 1.3 session resumption, both the `+2,272-byte` key share payload and the `~4.5 ms` handshake overhead are amortized across requests, making `X25519MLKEM768` practical with minimal impact on application latency.

### 3. TLS 1.3 Session Resumption Test & Benchmark

In TLS 1.3, `NewSessionTicket` allows clients to resume an authenticated mTLS session on subsequent TCP connections without repeating the server `CertificateRequest` (`16,439 bytes`), `Certificate` chains, or `CertificateVerify` signatures, while still preserving forward secrecy via `X25519MLKEM768` PSK+DHE key exchange.

#### Verify Session Ticket Issuance and Resumption with `openssl s_client`

Notice the brief `sleep 0.5` before closing `stdin` (`Q`): in TLS 1.3, the server sends `NewSessionTicket` asynchronously *after* the `Finished` message, so closing `stdin` immediately can exit before OpenSSL saves the ticket.

```shell
# 1. Perform initial full mTLS handshake and save the TLS 1.3 session ticket
(sleep 0.5; echo "Q") | openssl s_client -connect localhost:8443 -servername localhost -tls1_3 \
  -groups X25519MLKEM768 \
  -cert /tmp/client_cert.pem \
  -key /tmp/client_key.pem \
  -CAfile src/main/resources/certs/ca_cert.pem \
  -sess_out /tmp/tls_sess.pem -brief

# 2. Resume the session and inspect handshake messages
(sleep 0.5; echo "Q") | openssl s_client -connect localhost:8443 -servername localhost -tls1_3 \
  -groups X25519MLKEM768 \
  -cert /tmp/client_cert.pem \
  -key /tmp/client_key.pem \
  -CAfile src/main/resources/certs/ca_cert.pem \
  -sess_in /tmp/tls_sess.pem -msg 2>&1 | grep -E "^(>>>|<<<) TLS 1\.[023], Handshake \[length|Reused"
```

Expected resumed handshake output:

```text
>>> TLS 1.3, Handshake [length 0dc6], ClientHello
<<< TLS 1.3, Handshake [length 04c0], ServerHello
<<< TLS 1.3, Handshake [length 0022], EncryptedExtensions
<<< TLS 1.3, Handshake [length 0034], Finished
>>> TLS 1.3, Handshake [length 0034], Finished
Reused, TLSv1.3, Cipher is TLS_AES_256_GCM_SHA384
<<< TLS 1.3, Handshake [length 0801], NewSessionTicket
```

As shown above, `CertificateRequest` (`16,439 bytes`), both `Certificate` messages, and both `CertificateVerify` signatures are skipped completely.

#### Compare `no-sessionid` vs. Session Resumption (200 requests, 8 parallel transfers)

Because `xargs` spawns 200 separate `curl` processes (each starting with an empty TLS session cache), testing session resumption requires a single `curl` process using `-Z --parallel-max 8` and `-K` with `--http1.1` + `Connection: close` (which forces a fresh TCP connection and TLS handshake per request while sharing the in-process OpenSSL session cache):

```shell
CURL_BIN="/opt/homebrew/opt/curl/bin/curl" # or "curl" on Linux with OpenSSL >= 3.5

for mode in "NO_RESUMPTION:--no-sessionid" "WITH_RESUMPTION:"; do
  label="${mode%%:*}"
  flag="${mode#*:}"
  for grp in X25519 X25519MLKEM768; do
    python3 - "$grp" "$flag" <<'PY' > /tmp/curl_200.cfg
import sys
grp, flag = sys.argv[1], sys.argv[2]
for i in range(200):
    if i > 0:
        print("next")
    print('url = "https://localhost:8443/api/v1/connection-info/info"')
    print('output = "/dev/null"')
    print('write-out = "%{http_code} %{time_connect} %{time_appconnect} %{time_total}\\n"')
    print('noproxy = "*"')
    print('http1.1')
    print('header = "Connection: close"')
    print('tlsv1.3')
    print(f'curves = "{grp}"')
    if flag == "--no-sessionid":
        print('no-sessionid')
    print('cert = "/tmp/client_cert.pem"')
    print('key = "/tmp/client_key.pem"')
    print('cacert = "src/main/resources/certs/ca_cert.pem"')
PY
    echo "=== $label | $grp ==="
    OUT_FILE="/tmp/bench_${label}_${grp}.txt"
    START_NS=$(python3 -c 'import time; print(time.perf_counter_ns())')
    "$CURL_BIN" -s -Z --parallel-max 8 -K /tmp/curl_200.cfg > "$OUT_FILE"
    END_NS=$(python3 -c 'import time; print(time.perf_counter_ns())')
    python3 - "$OUT_FILE" "$START_NS" "$END_NS" <<'PY'
import sys, statistics
path, s, e = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
wall_s = (e - s) / 1e9
rows = [line.strip().split() for line in open(path) if line.strip()]
ok = [r for r in rows if r[0] == "200"]
hs_ms = [(float(r[2]) - float(r[1])) * 1000 for r in ok]
tot_ms = [float(r[3]) * 1000 for r in ok]
pct = lambda v, p: sorted(v)[min(len(v) - 1, int(round((p / 100.0) * (len(v) - 1))))]
print(f"Status 200: {len(ok)}/{len(rows)}")
print(f"Wall time: {wall_s:.3f} s | Throughput: {len(ok)/wall_s:.2f} req/s")
print(f"TLS handshake (ms) -> avg: {statistics.mean(hs_ms):.2f}, p50: {pct(hs_ms, 50):.2f}, p95: {pct(hs_ms, 95):.2f}, max: {max(hs_ms):.2f}")
print(f"Total request (ms) -> avg: {statistics.mean(tot_ms):.2f}, p50: {pct(tot_ms, 50):.2f}, p95: {pct(tot_ms, 95):.2f}, max: {max(tot_ms):.2f}")
PY
    rm -f "$OUT_FILE" /tmp/curl_200.cfg
  done
done
```

Measured local results (`200/200` HTTP `200 OK`, `8` parallel transfers, fresh TCP connection per request via HTTP/1.1 `Connection: close`):

| Mode & Group | Wall Time | Throughput | TLS Handshake (`avg` / `p50` / `p95` / `max`) | Total Request (`avg` / `p50` / `p95` / `max`) |
|---|---|---|---|---|
| `NO_RESUMPTION` — `X25519` | `0.590 s` | `339.22 req/s` | `8.71` / `8.56` / `13.36` / `13.85 ms` | `16.45` / `16.47` / `17.34` / `28.48 ms` |
| `NO_RESUMPTION` — `X25519MLKEM768` | `0.601 s` | `332.68 req/s` | `9.05` / `8.67` / `13.81` / `14.60 ms` | `17.10` / `17.15` / `18.82` / `30.36 ms` |
| `WITH_RESUMPTION` — `X25519` | `0.498 s` | `401.66 req/s` | `5.99` / `6.13` / `10.20` / `13.75 ms` | `13.36` / `13.17` / `13.96` / `18.40 ms` |
| `WITH_RESUMPTION` — `X25519MLKEM768` | `0.515 s` | `388.10 req/s` | `6.37` / `6.46` / `10.62` / `14.58 ms` | `14.07` / `13.93` / `14.69` / `23.36 ms` |

**Key takeaways:**

- Enabling TLS 1.3 session resumption reduces median TLS handshake latency by **`~28%` for `X25519`** (`8.56 ms` → `6.13 ms`) and **`~25%` for `X25519MLKEM768`** (`8.67 ms` → `6.46 ms`), while boosting throughput (`339.22` → `401.66 req/s` for `X25519`, `332.68` → `388.10 req/s` for `X25519MLKEM768`), because mTLS certificate chains and signature verifications are bypassed after the initial handshake.
- Under session resumption, `X25519MLKEM768` and `X25519` perform within **`0.33 ms` at p50** (`6.46 ms` vs. `6.13 ms`, and `0.38 ms` on average), demonstrating that hybrid post-quantum key exchange with forward secrecy adds negligible overhead in real-world mTLS deployments.
- Remember to remove temporary files when finished (`rm -f /tmp/client_cert.pem /tmp/client_key.pem /tmp/tls_sess.pem`).

#### 4. Native Image Benchmark (GraalVM CE 25 on Fedora 45)

The same benchmark suite was executed against the Quarkus native executable compiled with GraalVM CE 25.6.5.1+2.1 (build 25.0.5.1+2-jvmci-25.6-b29) on Fedora 45, confirming that X25519MLKEM768 works out-of-the-box in native mode as well (`./mvnw package -Dnative`).

##### Multi-process xargs (200 requests, 8 workers, --no-sessionid)

| Metric | X25519 (Classical) | X25519MLKEM768 (Hybrid PQC) |
|----------|----------|----------|
| Wall Time (200 full handshakes) | 1.077 s | 1.106 s |
| Throughput | 185.72 req/s | 180.76 req/s |
| TLS Handshake Latency (avg / p50 / p95 / max) | 16.25 / 16.36 / 25.51 / 34.28 ms | 17.54 / 17.77 / 25.49 / 28.57 ms |
| Total Request Latency (avg / p50 / p95 / max) | 23.29 / 23.56 / 33.48 / 44.17 ms | 24.33 / 24.05 / 33.42 / 43.90 ms |

##### Single-process curl -Z --parallel-max 8 (NO_RESUMPTION vs. WITH_RESUMPTION)

| Mode & Group | Wall Time | Throughput | TLS Handshake (avg / p50 / p95 / max) | Total Request (avg / p50 / p95 / max) |
|----------|----------|----------|----------|----------|
| NO_RESUMPTION — X25519 | 0.588 s | 339.89 req/s | 11.94 / 11.55 / 19.04 / 24.08 ms | 20.46 / 20.32 / 29.40 / 39.80 ms |
| NO_RESUMPTION — X25519MLKEM768 | 0.586 s | 341.51 req/s | 12.32 / 12.22 / 19.17 / 22.46 ms | 20.72 / 20.83 / 30.47 / 41.54 ms |
| WITH_RESUMPTION — X25519 | 0.414 s | 482.71 req/s | 7.36 / 7.07 / 14.81 / 18.47 ms | 14.45 / 14.46 / 22.03 / 32.89 ms |
| WITH_RESUMPTION — X25519MLKEM768 | 0.415 s | 482.37 req/s | 7.46 / 7.09 / 14.45 / 19.61 ms | 14.77 / 14.49 / 22.16 / 24.13 ms |

##### Key Takeaways

- **The practical cost of hybrid post-quantum key exchange is very small in a real mTLS deployment.** Across the measured native-image scenarios, X25519MLKEM768 adds approximately **0.3–1.4 ms** to TLS handshake latency compared to classical X25519. In practice, handshake cost is dominated by certificate chain validation, CertificateVerify operations, truststore processing, network stack overhead, and operating system scheduling variability.

- **No meaningful throughput difference was observed between X25519 and X25519MLKEM768.** While small run-to-run differences appear in the measurements, the observed throughput and latency values remain close enough that both configurations can be considered operationally equivalent for this workload. The benchmark provides no evidence that hybrid post-quantum TLS introduces a significant scalability penalty.

- **TLS 1.3 session resumption provides substantially greater benefits than any difference between classical and hybrid key exchange.** Enabling session resumption increased throughput from approximately **340 req/s to 483 req/s** (about **+42%**) while reducing median handshake latency from approximately **12 ms to 7 ms**. Eliminating repeated certificate exchange and signature verification has a far larger impact than the choice of key exchange algorithm.

- **Native Image preserves TLS performance characteristics while maintaining full functionality.** The native executable successfully supports:
  - Mutual TLS (mTLS)
  - TLS Registry integration
  - Dynamic truststore reload
  - HTTP/2
  - TLS 1.3
  - X25519MLKEM768 hybrid post-quantum key exchange

  without requiring application-level code changes or TLS-specific native-image configuration.

- **Hybrid post-quantum TLS is operationally practical today.** For applications already using mTLS, the additional overhead introduced by X25519MLKEM768 is negligible compared to the overall TLS handshake cost and becomes almost invisible when combined with HTTP/2 connection reuse or TLS 1.3 session resumption.

##### Conclusion

The benchmark demonstrates that hybrid post-quantum TLS using X25519MLKEM768 can be enabled on Quarkus Native Image with minimal operational impact. In this workload, the dominant contributors to handshake latency are certificate processing and mTLS authentication rather than the ML-KEM-768 cryptographic operations themselves.

For production deployments using HTTP/2, persistent connections, or TLS 1.3 session resumption, the remaining performance difference between classical TLS and hybrid post-quantum TLS becomes effectively negligible while providing protection against future "Harvest Now, Decrypt Later" attacks.

## Load and Performance Testing with k6

The repository includes k6 scenarios for the mTLS APIs described in the [advanced Postman and multiple-certificate guide](src/main/docs/markdown/article/guida_avanzata_mtls_postman_cli_ambienti_certificati_multipli.md). They exercise the standard client certificate, the multi-role certificate, and a certificate whose roles are denied by the API. Load scenarios compare TLS 1.3 handshakes with X25519MLKEM768 enabled and with the classical X25519 baseline.

Install the latest [k6 release](https://grafana.com/docs/k6/latest/set-up/install-k6/) (the current release is k6 2.4.0) and OpenSSL. The runner requires k6 to be built with Go 1.24 or newer for X25519MLKEM768 support. Start the application in another terminal:

```shell
./mvnw quarkus:dev
```

Run the smoke scenarios, the load test, or the complete suite:

```shell
bash src/main/shell/performance-test/run-k6.sh smoke
bash src/main/shell/performance-test/run-k6.sh load
bash src/main/shell/performance-test/run-k6.sh all
```

### How the k6 script works

`src/main/k6/mtls-scenarios.js` follows k6's JavaScript execution model. Its initialization code reads the scenario settings from environment variables, and `export const options` is a special k6 export that configures the test before virtual users run: it loads the client certificate and key, restricts TLS to version 1.3, and selects either a single smoke-test iteration or the configured load-test scenario, thresholds, and connection-reuse behavior. The exported default function is the work each virtual user performs: it sends an HTTP request with `k6/http`, then uses `check()` to verify the expected status and, where applicable, the API response. The `scenario`, `certificate`, and `key_exchange` request tags label k6 metrics for filtering and comparison; they do not themselves configure TLS. The Bash runner prepares the certificate files and sets the environment variables and Go TLS profile before launching k6.

`all` runs the three certificate smoke tests followed by classical and hybrid load tests. Load tests default to 8 virtual users for 30 seconds and create a fresh connection per request; the p95 thresholds for HTTP latency and TLS handshaking default to 1000 ms. Results are saved under `target/k6-results/`. Adjust the workload and target with environment variables:

```shell
K6_BASE_URL=https://localhost:8443 \
K6_VUS=8 K6_DURATION=30s K6_HTTP_P95_MS=1000 \
bash src/main/shell/performance-test/run-k6.sh all
```

The runner converts the sample PKCS#12 certificates to temporary PEM files and removes them on exit. It reads their passwords from `src/test/resources/application.properties`; optional `K6_P12_PASSWORD_CLIENT_1`, `K6_P12_PASSWORD_CLIENT_2`, and `K6_P12_PASSWORD_CLIENT_3` variables override those values. The test CA is trusted by default; set `K6_CA_CERT` to use a different CA bundle. Passwords and private keys are not written to the k6 output.

The `key_exchange` value in the JavaScript request's `tags` is only k6 metric metadata: it labels samples and does not configure or constrain TLS. The runner separately selects the client TLS behavior before starting k6 by setting Go's `GODEBUG` `tlsmlkem` option (`tlsmlkem=1` enables the hybrid group; `tlsmlkem=0` disables it). This controls which groups the client can offer, while the actual group is still negotiated with the server. Although Go's `crypto/tls` makes that negotiated group available as `ConnectionState.CurveID`, k6 2.4.0 does not expose it on the JavaScript `http.Response`; therefore these scenarios cannot assert the selected group from the response or the tag. Use a TLS client that reports negotiated groups, such as a suitable OpenSSL-backed `curl` or `openssl s_client`, to verify the live handshake.

A sample terminal recording is available at [`asciinema/k6-mtls.cast`](asciinema/k6-mtls.cast) and can be replayed with `asciinema play asciinema/k6-mtls.cast`.

[![asciicast](https://asciinema.org/a/uVVO0X7Hw9wjfoar.svg)](https://asciinema.org/a/uVVO0X7Hw9wjfoar)

## Related Guides

- Eclipse Vert.x ([guide](https://quarkus.io/guides/vertx)): Write reactive applications with the Vert.x API
- ArC ([guide](https://quarkus.io/guides/cdi-reference)): Build time CDI dependency injection
- REST ([guide](https://quarkus.io/guides/rest)): A Jakarta REST implementation utilizing build time processing and Vert.x. This extension is not compatible with the quarkus-resteasy extension, or any of the extensions that depend on it.
- REST Jackson ([guide](https://quarkus.io/guides/rest#json-serialisation)): Jackson serialization support for Quarkus REST. This extension is not compatible with the quarkus-resteasy extension, or any of the extensions that depend on it

## Team Tools

Antonio Musarra's Blog Team would like inform that JetBrains is helping by provided IDE to develop the application. Thanks to its support [program for an Open Source projects](https://www.jetbrains.com/community/opensource/) !

![IntelliJ IDEA logo](https://resources.jetbrains.com/storage/products/company/brand/logos/IntelliJ_IDEA.png)
