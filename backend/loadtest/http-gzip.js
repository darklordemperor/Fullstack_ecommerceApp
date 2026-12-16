// k6's http module, sending Accept-Encoding: gzip on every request the way
// the real clients do (Dio in the Flutter app, browsers for the dashboard).
// k6 sends no Accept-Encoding by itself, which would hide response
// compression from the measurements; it decompresses gzip responses, and
// its data_received metric counts the bytes on the wire.
import k6http from 'k6/http';

const withGzip = (params = {}) => ({
  ...params,
  headers: { 'Accept-Encoding': 'gzip', ...(params.headers || {}) },
});

export default {
  get: (url, params) => k6http.get(url, withGzip(params)),
  post: (url, body, params) => k6http.post(url, body, withGzip(params)),
  put: (url, body, params) => k6http.put(url, body, withGzip(params)),
  del: (url, body, params) => k6http.del(url, body, withGzip(params)),
  expectedStatuses: (...statuses) => k6http.expectedStatuses(...statuses),
};
