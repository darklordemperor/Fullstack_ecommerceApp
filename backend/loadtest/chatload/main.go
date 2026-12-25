// Command chatload is a load test of live chat (Server-Sent Events) across
// two API instances that share chat events through Redis.
//
// It registers customers, has each start a conversation with the demo shop,
// opens every customer's event stream, then has the shop reply in rounds,
// each reply posted to the other instance than the one holding the stream.
// It measures how long each reply takes to arrive as a "changed" event and
// fails when a stream does not connect, a reply never arrives, or the 95th
// percentile is too slow.
//
// Run it with backend/scripts/chat-load-test.ps1, which starts the stack in
// testdata/docker-compose.chatload.yml and removes it afterwards. Never point
// it at a shared or production API: it registers customers and writes chats.
//
// Environment: API_A and API_B (default http://localhost:18091/api/v1 and
// :18092), CONVERSATIONS (200), ROUNDS (5), DELIVERY_TIMEOUT (5s),
// P95_LIMIT (1s), SUMMARY (results/chat-summary.json).
package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"math"
	"net/http"
	"os"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

const (
	sellerEmail      = "seller@example.com"
	sellerPassword   = "abc12345"
	customerPassword = "ChatLoad12345"
	privacyVersion   = "2026-12-25.2"
	setupConcurrency = 20
)

type config struct {
	apiA, apiB      string
	conversations   int
	rounds          int
	deliveryTimeout time.Duration
	p95Limit        time.Duration
	summaryPath     string
}

type summary struct {
	Conversations     int      `json:"conversations"`
	StreamsConnected  int      `json:"streams_connected"`
	Replies           int      `json:"replies"`
	Delivered         int      `json:"delivered"`
	Missed            int      `json:"missed"`
	PostFailures      int      `json:"post_failures"`
	StreamsEndedEarly int64    `json:"streams_ended_early"`
	LatencyP50Ms      float64  `json:"latency_p50_ms"`
	LatencyP95Ms      float64  `json:"latency_p95_ms"`
	LatencyP99Ms      float64  `json:"latency_p99_ms"`
	LatencyMaxMs      float64  `json:"latency_max_ms"`
	P95LimitMs        float64  `json:"p95_limit_ms"`
	Passed            bool     `json:"passed"`
	Failures          []string `json:"failures,omitempty"`
}

// conversation is one customer's chat with the shop and its open stream.
type conversation struct {
	id        string
	token     string
	streamAPI string
	postAPI   string
	events    chan time.Time
}

func main() {
	cfg := loadConfig()
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	result, err := run(ctx, cfg)
	if err != nil {
		log.Fatalf("chat load test: %v", err)
	}
	if err := writeSummary(cfg.summaryPath, result); err != nil {
		log.Printf("write summary: %v", err)
	}
	printed, err := json.MarshalIndent(result, "", "  ")
	if err != nil {
		log.Fatalf("encode summary: %v", err)
	}
	fmt.Println(string(printed))
	if !result.Passed {
		os.Exit(1)
	}
}

func loadConfig() config {
	return config{
		apiA:            env("API_A", "http://localhost:18091/api/v1"),
		apiB:            env("API_B", "http://localhost:18092/api/v1"),
		conversations:   envInt("CONVERSATIONS", 200),
		rounds:          envInt("ROUNDS", 5),
		deliveryTimeout: envDuration("DELIVERY_TIMEOUT", 5*time.Second),
		p95Limit:        envDuration("P95_LIMIT", time.Second),
		summaryPath:     env("SUMMARY", filepath.Join("loadtest", "results", "chat-summary.json")),
	}
}

func run(ctx context.Context, cfg config) (summary, error) {
	client := &http.Client{Timeout: 30 * time.Second}
	seller, err := login(ctx, client, cfg.apiA, sellerEmail, sellerPassword)
	if err != nil {
		return summary{}, fmt.Errorf("seller login: %w", err)
	}
	runID := strconv.FormatInt(time.Now().UnixNano(), 36)

	chats := make([]*conversation, cfg.conversations)
	err = forEach(cfg.conversations, setupConcurrency, func(i int) error {
		chat, err := startConversation(ctx, client, cfg, seller.User.ID, runID, i)
		chats[i] = chat
		return err
	})
	if err != nil {
		return summary{}, fmt.Errorf("set up conversations: %w", err)
	}

	// Streams have no client timeout: they stay open until the test ends.
	streamClient := &http.Client{}
	streamCtx, stopStreams := context.WithCancel(ctx)
	defer stopStreams()
	var connected sync.WaitGroup
	var connectedCount, endedEarly atomic.Int64
	for _, chat := range chats {
		connected.Add(1)
		go listen(streamCtx, streamClient, chat, &connected, &connectedCount, &endedEarly)
	}
	waitTimeout(&connected, 30*time.Second)

	result := summary{
		Conversations:    cfg.conversations,
		StreamsConnected: int(connectedCount.Load()),
		P95LimitMs:       ms(cfg.p95Limit),
	}
	var mu sync.Mutex
	latencies := make([]time.Duration, 0, cfg.conversations*cfg.rounds)
	for round := 1; round <= cfg.rounds; round++ {
		_ = forEach(len(chats), 50, func(i int) error {
			chat := chats[i]
			drain(chat.events)
			started := time.Now()
			postErr := post(ctx, client, chat.postAPI+"/conversations/"+chat.id+"/messages", seller.Token,
				map[string]any{"body": fmt.Sprintf("Reply %d to conversation %d", round, i)}, nil)
			mu.Lock()
			defer mu.Unlock()
			result.Replies++
			if postErr != nil {
				result.PostFailures++
				return nil
			}
			select {
			case arrived := <-chat.events:
				result.Delivered++
				latencies = append(latencies, arrived.Sub(started))
			case <-time.After(cfg.deliveryTimeout):
				result.Missed++
			}
			return nil
		})
	}
	stopStreams()
	result.StreamsEndedEarly = endedEarly.Load()

	slices.Sort(latencies)
	result.LatencyP50Ms = ms(percentile(latencies, 0.50))
	result.LatencyP95Ms = ms(percentile(latencies, 0.95))
	result.LatencyP99Ms = ms(percentile(latencies, 0.99))
	if len(latencies) > 0 {
		result.LatencyMaxMs = ms(latencies[len(latencies)-1])
	}
	result.Failures = thresholds(result, cfg)
	result.Passed = len(result.Failures) == 0
	return result, nil
}

func thresholds(result summary, cfg config) []string {
	var failures []string
	if result.StreamsConnected != result.Conversations {
		failures = append(failures, fmt.Sprintf("%d of %d streams connected", result.StreamsConnected, result.Conversations))
	}
	if result.PostFailures > 0 {
		failures = append(failures, fmt.Sprintf("%d replies were refused", result.PostFailures))
	}
	if result.Missed > 0 {
		failures = append(failures, fmt.Sprintf("%d replies never arrived within %s", result.Missed, cfg.deliveryTimeout))
	}
	if result.StreamsEndedEarly > 0 {
		failures = append(failures, fmt.Sprintf("%d streams ended during the test", result.StreamsEndedEarly))
	}
	if result.LatencyP95Ms > ms(cfg.p95Limit) {
		failures = append(failures, fmt.Sprintf("p95 delivery %.0f ms is over %s", result.LatencyP95Ms, cfg.p95Limit))
	}
	return failures
}

type session struct {
	Token string `json:"token"`
	User  struct {
		ID string `json:"id"`
	} `json:"user"`
}

func login(ctx context.Context, client *http.Client, api, email, password string) (session, error) {
	var out session
	err := post(ctx, client, api+"/auth/login", "", map[string]any{"email": email, "password": password}, &out)
	return out, err
}

// startConversation registers customer i, signs in and opens a chat with the
// shop. Streams alternate between the instances; the shop posts to the other.
func startConversation(
	ctx context.Context,
	client *http.Client,
	cfg config,
	sellerID, runID string,
	i int,
) (*conversation, error) {
	email := fmt.Sprintf("chatload-%s-%d@example.com", runID, i)
	if err := post(ctx, client, cfg.apiA+"/auth/register", "", map[string]any{
		"name": "Chat", "lastname": fmt.Sprintf("Load %d", i), "age": 30, "gender": "Other",
		"email": email, "address": "Bangkok", "password": customerPassword,
		"confirm_password": customerPassword, "accept_privacy_policy": true,
		"privacy_policy_version": privacyVersion,
	}, nil); err != nil {
		return nil, fmt.Errorf("register %s: %w", email, err)
	}
	customer, err := login(ctx, client, cfg.apiA, email, customerPassword)
	if err != nil {
		return nil, fmt.Errorf("login %s: %w", email, err)
	}
	var started struct {
		Conversation struct {
			ID string `json:"id"`
		} `json:"conversation"`
	}
	if err := post(ctx, client, cfg.apiA+"/conversations", customer.Token, map[string]any{
		"seller_id": sellerID, "body": fmt.Sprintf("Load test question %d", i),
	}, &started); err != nil {
		return nil, fmt.Errorf("start conversation %d: %w", i, err)
	}
	streamAPI, postAPI := cfg.apiA, cfg.apiB
	if i%2 == 1 {
		streamAPI, postAPI = cfg.apiB, cfg.apiA
	}
	return &conversation{
		id: started.Conversation.ID, token: customer.Token,
		streamAPI: streamAPI, postAPI: postAPI, events: make(chan time.Time, 16),
	}, nil
}

// listen holds the customer's event stream open and timestamps each change.
func listen(
	ctx context.Context,
	client *http.Client,
	chat *conversation,
	connected *sync.WaitGroup,
	connectedCount, endedEarly *atomic.Int64,
) {
	signalled := false
	signal := func() {
		if !signalled {
			signalled = true
			connected.Done()
		}
	}
	defer signal()
	request, err := http.NewRequestWithContext(ctx, http.MethodGet,
		chat.streamAPI+"/conversations/"+chat.id+"/events", nil)
	if err != nil {
		return
	}
	request.Header.Set("Authorization", "Bearer "+chat.token)
	request.Header.Set("Accept", "text/event-stream")
	response, err := client.Do(request)
	if err != nil {
		return
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return
	}
	scanner := bufio.NewScanner(response.Body)
	for scanner.Scan() {
		line := scanner.Text()
		switch {
		case strings.HasPrefix(line, ": connected"):
			connectedCount.Add(1)
			signal()
		case line == "event: changed":
			select {
			case chat.events <- time.Now():
			default:
			}
		}
	}
	if ctx.Err() == nil {
		endedEarly.Add(1)
	}
}

func post(ctx context.Context, client *http.Client, url, token string, body, out any) error {
	encoded, err := json.Marshal(body)
	if err != nil {
		return err
	}
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(encoded))
	if err != nil {
		return err
	}
	request.Header.Set("Content-Type", "application/json")
	if token != "" {
		request.Header.Set("Authorization", "Bearer "+token)
	}
	response, err := client.Do(request)
	if err != nil {
		return err
	}
	defer response.Body.Close()
	payload, err := io.ReadAll(response.Body)
	if err != nil {
		return err
	}
	if response.StatusCode >= http.StatusMultipleChoices {
		return fmt.Errorf("POST %s: %d %s", url, response.StatusCode, strings.TrimSpace(string(payload)))
	}
	if out == nil {
		return nil
	}
	var envelope struct {
		Data json.RawMessage `json:"data"`
	}
	if err := json.Unmarshal(payload, &envelope); err != nil {
		return err
	}
	return json.Unmarshal(envelope.Data, out)
}

// forEach runs fn for 0..n-1 with at most limit at a time; the first error wins.
func forEach(n, limit int, fn func(int) error) error {
	slots := make(chan struct{}, limit)
	var wait sync.WaitGroup
	var once sync.Once
	var first error
	for i := range n {
		wait.Add(1)
		slots <- struct{}{}
		go func() {
			defer wait.Done()
			defer func() { <-slots }()
			if err := fn(i); err != nil {
				once.Do(func() { first = err })
			}
		}()
	}
	wait.Wait()
	return first
}

func waitTimeout(wait *sync.WaitGroup, timeout time.Duration) {
	done := make(chan struct{})
	go func() {
		wait.Wait()
		close(done)
	}()
	select {
	case <-done:
	case <-time.After(timeout):
	}
}

// drain drops events left over from an earlier round, so a reply is timed
// only against the event it causes.
func drain(events chan time.Time) {
	for {
		select {
		case <-events:
		default:
			return
		}
	}
}

func percentile(sorted []time.Duration, p float64) time.Duration {
	if len(sorted) == 0 {
		return 0
	}
	index := int(math.Ceil(p*float64(len(sorted)))) - 1
	return sorted[max(0, min(index, len(sorted)-1))]
}

func ms(d time.Duration) float64 {
	return math.Round(float64(d)/float64(time.Millisecond)*10) / 10
}

func writeSummary(path string, result summary) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o750); err != nil {
		return err
	}
	encoded, err := json.MarshalIndent(result, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(path, encoded, 0o600)
}

func env(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}

func envInt(name string, fallback int) int {
	value, err := strconv.Atoi(os.Getenv(name))
	if err != nil || value < 1 {
		return fallback
	}
	return value
}

func envDuration(name string, fallback time.Duration) time.Duration {
	value, err := time.ParseDuration(os.Getenv(name))
	if err != nil || value <= 0 {
		return fallback
	}
	return value
}
