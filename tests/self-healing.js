// 20virtual user
// 3 minute
// check http response
// gives requests, RPS, latency and request failed.

import http from 'k6/http';
import { check } from 'k6';

export const options = {
  vus: 20,
  duration: '3m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    checks: ['rate>0.99'],
  },
};

export default function () {
  const response = http.get('http://store-api:8080/products');

  check(response, {
    'status is 200': (r) => r.status === 200,
  });
}
