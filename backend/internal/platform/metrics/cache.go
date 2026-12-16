package metrics

import (
	"sort"
	"strconv"
	"strings"
)

// cacheResults counts cache lookups by cache and result.
var cacheResults = map[[2]string]uint64{}

// RecordCache counts one lookup in a cache (response) by result (hit, miss,
// not_modified).
func RecordCache(cache, result string) {
	mu.Lock()
	defer mu.Unlock()
	cacheResults[[2]string{cache, result}]++
}

// writeCaches appends the cache counter; the caller holds mu.
func writeCaches(b *strings.Builder) {
	keys := make([][2]string, 0, len(cacheResults))
	for key := range cacheResults {
		keys = append(keys, key)
	}
	sort.Slice(keys, func(i, j int) bool {
		if keys[i][0] != keys[j][0] {
			return keys[i][0] < keys[j][0]
		}
		return keys[i][1] < keys[j][1]
	})
	b.WriteString("# HELP cache_requests_total Lookups in an in-process cache by result.\n")
	b.WriteString("# TYPE cache_requests_total counter\n")
	for _, key := range keys {
		b.WriteString("cache_requests_total{cache=")
		writeLabel(b, key[0])
		b.WriteString(",result=")
		writeLabel(b, key[1])
		b.WriteString("} ")
		b.WriteString(strconv.FormatUint(cacheResults[key], 10))
		b.WriteString("\n")
	}
}
