package metrics

import (
	"runtime"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Background work, payments, emails and outside providers. Every label value
// is one of a few names in the code; ids and addresses never are.

type itemKey struct{ worker, result string }
type providerKey struct{ provider, operation string }

var (
	workerLastPoll   = map[string]int64{}
	workerItems      = map[itemKey]uint64{}
	paymentResults   = map[string]uint64{"paid": 0, "failed": 0, "mismatch": 0, "error": 0, "recovered": 0}
	emailResults     = map[string]uint64{"delivered": 0, "failed": 0}
	emailQueueDepth  func() int
	providerHists    = map[providerKey]*histData{}
	providerFailures = map[providerKey]uint64{}
	processStart     = time.Now()
)

// RecordWorkerPoll notes that a worker looked for work successfully.
func RecordWorkerPoll(worker string) {
	mu.Lock()
	defer mu.Unlock()
	workerLastPoll[worker] = time.Now().UTC().Unix()
	// The counters start at 0, so the first failure already is an increase.
	for _, result := range []string{"ok", "error"} {
		key := itemKey{worker, result}
		workerItems[key] += 0
	}
}

// RecordWorkerItem counts one item of background work.
func RecordWorkerItem(worker string, failed bool) {
	result := "ok"
	if failed {
		result = "error"
	}
	mu.Lock()
	defer mu.Unlock()
	workerItems[itemKey{worker, result}]++
}

// RecordPayment counts a settled payment (paid, failed), a webhook whose
// amount or currency does not match its checkout (mismatch), or one that
// could not be applied (error).
func RecordPayment(result string) {
	mu.Lock()
	defer mu.Unlock()
	if _, known := paymentResults[result]; known {
		paymentResults[result]++
	}
}

// RecordEmail counts a queued email that was delivered or given up (failed).
func RecordEmail(result string) {
	mu.Lock()
	defer mu.Unlock()
	if _, known := emailResults[result]; known {
		emailResults[result]++
	}
}

// ObserveEmailQueue reads the email queue's length at each scrape.
func ObserveEmailQueue(depth func() int) {
	mu.Lock()
	defer mu.Unlock()
	emailQueueDepth = depth
}

// RecordProviderCall records one call to an outside provider.
func RecordProviderCall(provider, operation string, duration time.Duration, failed bool) {
	seconds := duration.Seconds()
	key := providerKey{provider, operation}
	mu.Lock()
	defer mu.Unlock()
	h := providerHists[key]
	if h == nil {
		h = &histData{buckets: make([]uint64, len(bucketBounds))}
		providerHists[key] = h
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
		providerFailures[key]++
	}
}

// writeBusiness appends these series; the caller holds mu.
func writeBusiness(b *strings.Builder) {
	header(b, "worker_last_poll_unixtime", "gauge", "Last time a background worker looked for work, as Unix time.")
	for _, worker := range sortedKeys(workerLastPoll) {
		sample(b, "worker_last_poll_unixtime", strconv.FormatInt(workerLastPoll[worker], 10), "worker", worker)
	}

	header(b, "worker_items_total", "counter", "Items of background work by outcome.")
	items := make([]itemKey, 0, len(workerItems))
	for key := range workerItems {
		items = append(items, key)
	}
	sort.Slice(items, func(i, j int) bool {
		if items[i].worker != items[j].worker {
			return items[i].worker < items[j].worker
		}
		return items[i].result < items[j].result
	})
	for _, key := range items {
		sample(b, "worker_items_total", formatCount(workerItems[key]), "worker", key.worker, "result", key.result)
	}

	header(b, "payments_total", "counter", "Payments settled (paid, failed, or recovered: paid without a webhook) and refused (mismatch, error).")
	for _, result := range sortedKeys(paymentResults) {
		sample(b, "payments_total", formatCount(paymentResults[result]), "result", result)
	}

	header(b, "emails_total", "counter", "Queued emails delivered or given up.")
	for _, result := range sortedKeys(emailResults) {
		sample(b, "emails_total", formatCount(emailResults[result]), "result", result)
	}
	if emailQueueDepth != nil {
		header(b, "email_queue_depth", "gauge", "Emails waiting in this instance's memory.")
		sample(b, "email_queue_depth", strconv.Itoa(emailQueueDepth()))
	}

	writeProviders(b)

	header(b, "go_goroutines", "gauge", "Goroutines that currently exist.")
	sample(b, "go_goroutines", strconv.Itoa(runtime.NumGoroutine()))
	var memory runtime.MemStats
	runtime.ReadMemStats(&memory)
	header(b, "go_memstats_heap_alloc_bytes", "gauge", "Heap bytes in use.")
	sample(b, "go_memstats_heap_alloc_bytes", formatCount(memory.HeapAlloc))
	header(b, "process_start_time_seconds", "gauge", "Start of the process as Unix time.")
	sample(b, "process_start_time_seconds", strconv.FormatInt(processStart.Unix(), 10))
}

func writeProviders(b *strings.Builder) {
	keys := make([]providerKey, 0, len(providerHists))
	for key := range providerHists {
		keys = append(keys, key)
	}
	sort.Slice(keys, func(i, j int) bool {
		if keys[i].provider != keys[j].provider {
			return keys[i].provider < keys[j].provider
		}
		return keys[i].operation < keys[j].operation
	})
	const name = "provider_request_duration_seconds"
	header(b, name, "histogram", "Calls to outside providers (payments, push, mail) in seconds.")
	for _, key := range keys {
		h := providerHists[key]
		labels := []string{"provider", key.provider, "operation", key.operation}
		var cumulative uint64
		for i, bound := range bucketBounds {
			cumulative += h.buckets[i]
			le := strconv.FormatFloat(bound, 'g', -1, 64)
			sample(b, name+"_bucket", formatCount(cumulative), append(labels, "le", le)...)
		}
		sample(b, name+"_bucket", formatCount(h.count), append(labels, "le", "+Inf")...)
		sample(b, name+"_sum", strconv.FormatFloat(h.sum, 'g', -1, 64), labels...)
		sample(b, name+"_count", formatCount(h.count), labels...)
	}
	header(b, "provider_request_failures_total", "counter", "Calls to outside providers that returned an error.")
	for _, key := range keys {
		sample(b, "provider_request_failures_total", formatCount(providerFailures[key]),
			"provider", key.provider, "operation", key.operation)
	}
}

func header(b *strings.Builder, name, kind, help string) {
	b.WriteString("# HELP " + name + " " + help + "\n# TYPE " + name + " " + kind + "\n")
}

// sample writes one line; labels alternate names and values.
func sample(b *strings.Builder, name, value string, labels ...string) {
	b.WriteString(name)
	for i := 0; i < len(labels); i += 2 {
		if i == 0 {
			b.WriteByte('{')
		} else {
			b.WriteByte(',')
		}
		b.WriteString(labels[i] + "=")
		writeLabel(b, labels[i+1])
	}
	if len(labels) > 0 {
		b.WriteByte('}')
	}
	b.WriteString(" " + value + "\n")
}

func formatCount(value uint64) string { return strconv.FormatUint(value, 10) }

func sortedKeys[V any](values map[string]V) []string {
	keys := make([]string, 0, len(values))
	for key := range values {
		keys = append(keys, key)
	}
	sort.Strings(keys)
	return keys
}
