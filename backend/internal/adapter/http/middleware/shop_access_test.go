package middleware

import (
	"os"
	"regexp"
	"strings"
	"testing"
)

// A typing mistake in StaffRoutes would close a page to staff without a word,
// so every entry must be a route of the API document.
func TestStaffRoutesExist(t *testing.T) {
	document, err := os.ReadFile("../../../../api/openapi.yaml")
	if err != nil {
		t.Fatal(err)
	}
	routes := map[string]bool{}
	path := ""
	for line := range strings.Lines(string(document)) {
		line = strings.TrimRight(line, "\r\n")
		if strings.HasPrefix(line, "  /") {
			path = regexp.MustCompile(`\{([^}]+)\}`).ReplaceAllString(strings.TrimSuffix(strings.TrimSpace(line), ":"), ":$1")
		}
		if method := regexp.MustCompile(`^    (get|post|put|patch|delete):`).FindStringSubmatch(line); method != nil {
			routes[strings.ToUpper(method[1])+" "+path] = true
		}
	}
	for route, asks := range StaffRoutes {
		if !routes[route] {
			t.Errorf("%s is not in the API document", route)
		}
		if asks.Permission == "" {
			t.Errorf("%s asks for no permission", route)
		}
		if !strings.HasPrefix(route, "GET ") && asks.Action == "" && route != "POST /seller/images" {
			t.Errorf("%s changes the shop without a log entry", route)
		}
	}
}
