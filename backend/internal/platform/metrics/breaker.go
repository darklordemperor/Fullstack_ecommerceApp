package metrics

import (
	"sort"
	"strings"
)

// breakerOpen holds each circuit breaker's state (1 open, 0 closed).
var breakerOpen = map[string]bool{}

// RecordBreakerState records a circuit breaker opening or closing.
func RecordBreakerState(name string, open bool) {
	mu.Lock()
	defer mu.Unlock()
	breakerOpen[name] = open
}

// writeBreakers appends the breaker gauge; the caller holds mu.
func writeBreakers(b *strings.Builder) {
	names := make([]string, 0, len(breakerOpen))
	for name := range breakerOpen {
		names = append(names, name)
	}
	sort.Strings(names)
	b.WriteString("# HELP circuit_breaker_open Whether calls to an outside provider are refused (1) after a run of failures.\n")
	b.WriteString("# TYPE circuit_breaker_open gauge\n")
	for _, name := range names {
		value := "0"
		if breakerOpen[name] {
			value = "1"
		}
		b.WriteString("circuit_breaker_open{provider=")
		writeLabel(b, name)
		b.WriteString("} " + value + "\n")
	}
}
