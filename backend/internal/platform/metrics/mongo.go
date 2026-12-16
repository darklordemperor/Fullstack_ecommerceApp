package metrics

import (
	"sort"
	"strconv"
	"strings"
	"time"
)

// MongoDB command metrics: one latency histogram and one failure counter per
// (command, collection). Both labels come from the application's own
// queries (find, aggregate, insert... on its ~40 collections), so the series
// count stays small; command documents are never recorded.

type mongoKey struct{ command, collection string }

var (
	mongoHists    = map[mongoKey]*histData{}
	mongoFailures = map[mongoKey]uint64{}
)

// RecordMongoCommand records one finished MongoDB command.
func RecordMongoCommand(command, collection string, duration time.Duration, failed bool) {
	seconds := duration.Seconds()
	key := mongoKey{command, collection}
	mu.Lock()
	defer mu.Unlock()
	h := mongoHists[key]
	if h == nil {
		h = &histData{buckets: make([]uint64, len(bucketBounds))}
		mongoHists[key] = h
	}
	h.sum += seconds
	h.count++
	for i, bound := range bucketBounds {
		if seconds <= bound {
			h.buckets[i]++
			break
		}
	}
	if failed {
		mongoFailures[key]++
	}
}

// writeMongo appends the MongoDB series; the caller holds mu.
func writeMongo(b *strings.Builder) {
	keys := make([]mongoKey, 0, len(mongoHists))
	for key := range mongoHists {
		keys = append(keys, key)
	}
	sort.Slice(keys, func(i, j int) bool {
		if keys[i].collection != keys[j].collection {
			return keys[i].collection < keys[j].collection
		}
		return keys[i].command < keys[j].command
	})
	labels := func(key mongoKey) string {
		var l strings.Builder
		l.WriteString("command=")
		writeLabel(&l, key.command)
		l.WriteString(",collection=")
		writeLabel(&l, key.collection)
		return l.String()
	}

	b.WriteString("# HELP mongodb_command_duration_seconds MongoDB command latency in seconds, as the driver saw it.\n")
	b.WriteString("# TYPE mongodb_command_duration_seconds histogram\n")
	for _, key := range keys {
		h := mongoHists[key]
		label := labels(key)
		var cumulative uint64
		for i, bound := range bucketBounds {
			cumulative += h.buckets[i]
			b.WriteString("mongodb_command_duration_seconds_bucket{" + label + ",le=\"" +
				strconv.FormatFloat(bound, 'g', -1, 64) + "\"} " + strconv.FormatUint(cumulative, 10) + "\n")
		}
		b.WriteString("mongodb_command_duration_seconds_bucket{" + label + ",le=\"+Inf\"} " +
			strconv.FormatUint(h.count, 10) + "\n")
		b.WriteString("mongodb_command_duration_seconds_sum{" + label + "} " +
			strconv.FormatFloat(h.sum, 'g', -1, 64) + "\n")
		b.WriteString("mongodb_command_duration_seconds_count{" + label + "} " +
			strconv.FormatUint(h.count, 10) + "\n")
	}

	b.WriteString("# HELP mongodb_command_failures_total MongoDB commands that returned an error.\n")
	b.WriteString("# TYPE mongodb_command_failures_total counter\n")
	for _, key := range keys {
		b.WriteString("mongodb_command_failures_total{" + labels(key) + "} " +
			strconv.FormatUint(mongoFailures[key], 10) + "\n")
	}
}
