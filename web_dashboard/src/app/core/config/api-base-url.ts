import { InjectionToken } from '@angular/core';

interface RuntimeConfig {
  readonly apiBaseUrl?: string;
}

declare global {
  interface Window {
    readonly __APP_CONFIG__?: RuntimeConfig;
  }
}

export const API_BASE_URL = new InjectionToken<string>('API_BASE_URL', {
  providedIn: 'root',
  factory: resolveApiBaseUrl,
});

export function resolveApiBaseUrl(): string {
  const configured = window.__APP_CONFIG__?.apiBaseUrl?.replace(/\/$/, '');
  if (configured) return configured;

  if (['localhost', '127.0.0.1'].includes(window.location.hostname)) {
    return `${window.location.protocol}//${window.location.hostname}:8080/api/v1`;
  }
  return `${window.location.origin}/api/v1`;
}
