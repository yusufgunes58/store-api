import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter } from 'k6/metrics';

const v1Responses = new Counter('v1_version_responses');
const v2Responses = new Counter('v2_version_responses');
const unexpectedResponses = new Counter('unexpected_version_responses');

export const options = {
  vus: 20,
  duration: '3m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    checks: ['rate>0.99'],
  },
};

export default function () {
  const productsResponse = http.get('http://store-api:8080/products');

  check(productsResponse, {
    'products status is 200': (r) => r.status === 200,
  });

  const versionResponse = http.get(
    'http://store-api:8080/version',
    { responseCallback: http.expectedStatuses(200, 404) }
  );

  let validVersion = false;

  if (versionResponse.status === 404) {
    v1Responses.add(1);
    validVersion = true;
  } else if (versionResponse.status === 200) {
    try {
      if (JSON.parse(versionResponse.body).version === 'v2') {
        v2Responses.add(1);
        validVersion = true;
      } else {
        unexpectedResponses.add(1);
      }
    } catch (_) {
      unexpectedResponses.add(1);
    }
  } else {
    unexpectedResponses.add(1);
  }

  check(versionResponse, {
    'version endpoint belongs to v1 or v2': () => validVersion,
  });

  sleep(1);
}