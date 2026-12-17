import http from 'k6/http';
import { check } from 'k6';

const baseUrl = (__ENV.BASE_URL || 'https://localhost:8443').replace(/\/+$/, '');
const mode = __ENV.TEST_MODE || 'smoke';
const profile = __ENV.CERT_PROFILE || 'standard';
const keyExchange = __ENV.KEY_EXCHANGE || 'hybrid';
const expectedStatus = profile === 'no-role' ? 403 : 200;
const hostMatch = baseUrl.match(/^https?:\/\/(\[[^\]]+\]|[^/:]+)/i);
if (!hostMatch) {
  throw new Error(`BASE_URL must be an absolute HTTP(S) URL: ${baseUrl}`);
}

if (!['smoke', 'load'].includes(mode)) {
  throw new Error(`Unsupported TEST_MODE: ${mode}`);
}

if (!['standard', 'multi-role', 'no-role'].includes(profile)) {
  throw new Error(`Unsupported CERT_PROFILE: ${profile}`);
}

if (!['hybrid', 'classical'].includes(keyExchange)) {
  throw new Error(`Unsupported KEY_EXCHANGE: ${keyExchange}`);
}

const isLoadTest = mode === 'load';
const loadVus = Number(__ENV.LOAD_VUS || 8);
const duration = __ENV.LOAD_DURATION || '30s';
const httpP95Ms = Number(__ENV.HTTP_P95_MS || 1000);
const requestPath = profile === 'multi-role' || profile === 'no-role'
  ? '/api/v1/connection-info/user-identity'
  : '/api/v1/connection-info/info';

export const options = {
  tlsAuth: [
    {
      cert: open(__ENV.CLIENT_CERT),
      key: open(__ENV.CLIENT_KEY),
    },
  ],
  tlsVersion: {
    min: 'tls1.3',
    max: 'tls1.3',
  },
  noConnectionReuse: isLoadTest && __ENV.FULL_HANDSHAKES === 'true',
  thresholds: isLoadTest
    ? {
        checks: ['rate==1'],
        http_req_failed: ['rate<0.01'],
        http_req_duration: [`p(95)<${httpP95Ms}`],
        http_req_tls_handshaking: [`p(95)<${httpP95Ms}`],
      }
    : {
        checks: ['rate==1'],
      },
  ...(isLoadTest
    ? {
        scenarios: {
          mtls_api_load: {
            executor: 'constant-vus',
            vus: loadVus,
            duration,
          },
        },
      }
    : {
        vus: 1,
        iterations: 1,
      }),
};

export default function () {
  const response = http.get(`${baseUrl}${requestPath}`, {
    tags: {
      scenario: mode,
      certificate: profile,
      key_exchange: keyExchange,
    },
    responseCallback: http.expectedStatuses(expectedStatus),
  });

  const checks = {
    [`${requestPath} returns HTTP ${expectedStatus}`]: (r) => r.status === expectedStatus,
  };

  if (profile === 'standard' && response.status === 200) {
    checks['TLS 1.3 and client certificate are reported'] = (r) => {
      const body = r.json();
      return body.isSecure === true
        && body.protocol === 'TLSv1.3'
        && Boolean(body.client?.certCommonName);
    };
  }

  if (profile === 'multi-role' && response.status === 200) {
    checks['certificate roles are present'] = (r) => {
      const roles = r.json().roles;
      return ['User', 'Administrator', 'HorseManager'].every((role) => roles.includes(role));
    };
  }

  check(response, checks);
}
