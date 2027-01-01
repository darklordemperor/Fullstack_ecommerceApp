# How can support identify a failed request?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

A customer enters an invalid address.

```mermaid
flowchart TD
    A["Rejected input"] --> B["Error envelope"]
    B --> C["Form or support reference"]
```

## Follow the implementation

The client can branch on a stable code and show an explanation while support uses request and trace identifiers.

[response.go · L136–143](../../backend/internal/adapter/http/httpx/response.go#L136-L143)

```go
func Error(c *gin.Context, status int, code, message string) {
	c.JSON(status, gin.H{
		"error":      message,
		"code":       code,
		"request_id": c.GetString("request_id"),
		"trace_id":   observability.TraceID(c.Request.Context()),
	})
}
```

## Outcome and limits

Field validation preserves a map where a simple failure has one message. Assuming every error is a string loses form feedback. A trace identifier may exist without a sampled trace.

[response.go · L147–154](../../backend/internal/adapter/http/httpx/response.go#L147-L154)

```go
func ValidationError(c *gin.Context, fields map[string]string) {
	c.JSON(http.StatusBadRequest, gin.H{
		"error":      fields,
		"code":       CodeValidation,
		"request_id": c.GetString("request_id"),
		"trace_id":   observability.TraceID(c.Request.Context()),
	})
}
```

## Check it

[Verification source · observability_test.go](../../backend/internal/adapter/http/middleware/observability_test.go)

Compare the two error value types and their common fields with the API contract. Share only the references with support.

Related · [How can an operator follow one failed request?](request-logs.md)

---

Previous · [Why can checkout get a busy response?](load-shedding.md)

Next · [What does a second tap on Checkout do?](checkout-state.md)
