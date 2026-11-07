import { resolveApiBaseUrl } from './api-base-url';

describe('resolveApiBaseUrl', () => {
  afterEach(() => {
    Object.defineProperty(window, '__APP_CONFIG__', {
      configurable: true,
      value: undefined,
    });
  });

  it('uses and normalizes runtime configuration', () => {
    Object.defineProperty(window, '__APP_CONFIG__', {
      configurable: true,
      value: { apiBaseUrl: 'https://api.example.com/api/v1/' },
    });

    expect(resolveApiBaseUrl()).toBe('https://api.example.com/api/v1');
  });

  it('uses the local development backend by default', () => {
    expect(resolveApiBaseUrl()).toContain(':8080/api/v1');
  });
});
