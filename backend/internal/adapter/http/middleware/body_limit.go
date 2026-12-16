package middleware

import (
	"net/http"

	"github.com/gin-gonic/gin"

	"ecommerce/backend/internal/adapter/http/httpx"
)

// BodyLimit caps request bodies at limit bytes, so one client cannot make the
// server buffer or decode an arbitrarily large body. A declared
// Content-Length over the limit is refused at once with 413
// payload_too_large; a body without one (chunked) is cut off by
// http.MaxBytesReader when it passes the limit, which the handler's decoding
// then reports. Routes in exempt (gin route templates, such as the image
// uploads) set their own, larger limit and are left alone.
func BodyLimit(limit int64, exempt ...string) gin.HandlerFunc {
	skip := make(map[string]bool, len(exempt))
	for _, route := range exempt {
		skip[route] = true
	}
	return func(c *gin.Context) {
		if limit <= 0 || c.Request.Body == nil || skip[c.FullPath()] {
			c.Next()
			return
		}
		if c.Request.ContentLength > limit {
			httpx.Error(c, http.StatusRequestEntityTooLarge, httpx.CodePayloadTooLarge, "request body is too large")
			c.Abort()
			return
		}
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, limit)
		c.Next()
	}
}
