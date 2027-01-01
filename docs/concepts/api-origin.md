# Why does a deployed dashboard contact the wrong server?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

A dashboard build can run on different hosts.

```mermaid
flowchart TD
    A["Runtime configuration"] --> B["Local or same-origin fallback"]
    B --> C["HTTP client"]
```

## Follow the implementation

An explicit runtime API base wins. Localhost and loopback default to port 8080. Other hosts use the current origin and /api/v1.

[api-base-url.ts · L18–26](../../web_dashboard/src/app/core/config/api-base-url.ts#L18-L26)

```typescript
export function resolveApiBaseUrl(): string {
  const configured = window.__APP_CONFIG__?.apiBaseUrl?.replace(/\/$/, '');
  if (configured) return configured;

  if (['localhost', '127.0.0.1'].includes(window.location.hostname)) {
    return `${window.location.protocol}//${window.location.hostname}:8080/api/v1`;
  }
  return `${window.location.origin}/api/v1`;
}
```

## Outcome and limits

A missing proxy can send business requests to a static host. Check the destination before signing in, since the HTTP client attaches authentication headers.

[app.config.ts · L7–10](../../web_dashboard/src/app/app.config.ts#L7-L10)

```typescript
providers: [
  provideBrowserGlobalErrorListeners(),
  provideHttpClient(withInterceptors([authInterceptor])),
],
```

## Check it

Read the fallback branches with a local and a deployed hostname. Inspect only the request destination in browser tools.

[Read the local tests](../../web_dashboard/src/app/core/config/api-base-url.spec.ts) for the scope of the assertions.

Related · [Why does the host database URL fail in a container?](compose.md)

---

Previous · [Where does the dashboard get its authorization header?](browser-session.md)

Next · [What stops two starting replicas applying the same upgrade?](migrations.md)
