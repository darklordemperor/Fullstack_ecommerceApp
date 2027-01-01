# Where does the dashboard get its authorization header?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

A returning administrator opens a new dashboard view.

```mermaid
flowchart TD
    A["Browser storage"] --> B["HTTP interceptor"]
    B --> C["Bearer request"]
```

## Follow the implementation

The storage service reads browser localStorage. The registered interceptor clones a request and adds authorization when a token exists.

[token-storage.service.ts · L8–20](../../web_dashboard/src/app/core/auth/token-storage.service.ts#L8-L20)

```typescript
token(): string {
  return localStorage.getItem(tokenKey) ?? '';
}

save(token: string, refreshToken: string): void {
  localStorage.setItem(tokenKey, token);
  localStorage.setItem(refreshTokenKey, refreshToken);
}

clear(): void {
  localStorage.removeItem(tokenKey);
  localStorage.removeItem(refreshTokenKey);
}
```

## Outcome and limits

This storage is readable by scripts on the origin. Avoid sharing storage snapshots. The interceptor also adds correlation headers. Saving a refresh token alone does not prove automatic refresh.

[auth.interceptor.ts · L33–45](../../web_dashboard/src/app/core/http/auth.interceptor.ts#L33-L45)

```typescript
export const authInterceptor: HttpInterceptorFn = (request, next) => {
  const token = inject(TokenStorage).token();
  const traceId = randomHex(16);
  const requestId = traceId;
  const spanId = randomHex(8);
  const setHeaders: Record<string, string> = {
    'X-Request-ID': requestId,
    traceparent: `00-${traceId}-${spanId}-01`,
  };
  if (token) setHeaders['Authorization'] = `Bearer ${token}`;

  const tracedRequest = request.clone({ setHeaders });
  return next(tracedRequest).pipe(
```

## Check it

Follow the interceptor registration in app.config.ts and compare clear with save. Inspect header names only, never actual values.

[Read the local tests](../../web_dashboard/src/app/core/auth/token-storage.service.spec.ts) for the scope of the assertions.

Related · [Does an old access token keep working after a ban?](bearer-auth.md)

---

Previous · [Why does typing wait before the users table changes?](admin-search.md)

Next · [Why does a deployed dashboard contact the wrong server?](api-origin.md)
