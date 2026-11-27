import http from 'k6/http';
import { check } from 'k6';

export const options = {
  scenarios: {
    hpa_load: {
      executor: 'ramping-arrival-rate',
      startRate: 100,
      timeUnit: '1s',
      preAllocatedVUs: 50,
      maxVUs: 300,
      stages: [
        { target: 100, duration: '30s' },
        { target: 250, duration: '1m' },
        { target: 400, duration: '1m' },
        { target: 400, duration: '1m30s' },
      ],
    },
  },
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
