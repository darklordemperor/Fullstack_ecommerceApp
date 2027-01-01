# Why does a browser block an API call that works from a terminal?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

The browser checks whether a different origin can call the API.

```mermaid
flowchart TD
    A["Browser origin"] --> B["Allowed methods and headers"]
    B --> C["Readable response"]
```

## Follow the implementation

Gin uses the configured origin list and accepts headers such as Authorization, Idempotency-Key and traceparent.

[application.go · L468–481](../../backend/internal/app/application.go#L468-L481)

```go
router.Use(cors.New(cors.Config{
	AllowOrigins: cfg.AllowedOrigins,
	AllowMethods: []string{
		"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS",
	},
	AllowHeaders: []string{
		"Origin", "Content-Type", "Accept", "Authorization",
		"Idempotency-Key", middleware.RequestIDHeader, "traceparent",
	},
	ExposeHeaders: []string{
		middleware.RequestIDHeader,
		middleware.TraceIDHeader,
	},
}))
```

## Outcome and limits

The server exposes correlation headers so browser code can read them. Production checks reject missing or placeholder origins. CORS cannot grant a seller permission or authenticate a caller.

[config.go · L453–462](../../backend/internal/platform/config/config.go#L453-L462)

```go
if len(c.AllowedOrigins) == 0 {
	problems = append(problems, "CORS_ALLOWED_ORIGINS must contain the production web origins")
}
for _, origin := range c.AllowedOrigins {
	if !strings.HasPrefix(origin, "https://") ||
		isPlaceholderURL(origin) {
		problems = append(problems, "CORS_ALLOWED_ORIGINS must contain only production HTTPS origins")
		break
	}
}
```

## Check it

Compare the browser origin with CORS_ALLOWED_ORIGINS, then check the requested headers against the middleware list. Do not print authentication values.

Related · [Why does a deployed dashboard contact the wrong server?](api-origin.md)

---

Previous · [Can a fast checkout still oversell?](load-tests.md)

Next · [Why does a second field appear after sign-in?](login-form.md)
