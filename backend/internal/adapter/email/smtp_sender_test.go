package email

import (
	"context"
	"errors"
	"io"
	"mime"
	"mime/quotedprintable"
	"net"
	"net/mail"
	"net/textproto"
	"strconv"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestSMTPSenderDeliversUTF8PlainText(t *testing.T) {
	server := startFakeSMTP(t)
	sender := &SMTPSender{Host: "127.0.0.1", Port: server.port, From: "Shop <no-reply@shop.test>"}

	err := sender.Send(context.Background(), model.EmailMessage{
		To:      "ada@example.com",
		Subject: "Your code / รหัสของคุณ",
		Text:    "Code: 123456\nรหัสใช้ได้ 10 นาที",
	})
	if err != nil {
		t.Fatalf("send: %v", err)
	}

	received := <-server.messages
	if received.from != "no-reply@shop.test" || received.to != "ada@example.com" {
		t.Fatalf("unexpected envelope: %+v", received)
	}
	parsed, err := mail.ReadMessage(strings.NewReader(received.data))
	if err != nil {
		t.Fatalf("parse message: %v", err)
	}
	subject, err := new(mime.WordDecoder).DecodeHeader(parsed.Header.Get("Subject"))
	if err != nil || subject != "Your code / รหัสของคุณ" {
		t.Fatalf("subject = %q (%v)", subject, err)
	}
	body, err := io.ReadAll(quotedprintable.NewReader(parsed.Body))
	if err != nil {
		t.Fatalf("decode body: %v", err)
	}
	// textproto.DotReader turns CRLF into LF and keeps the final line break.
	if got := strings.TrimSuffix(string(body), "\n"); got != "Code: 123456\nรหัสใช้ได้ 10 นาที" {
		t.Fatalf("body = %q", got)
	}
	if parsed.Header.Get("Message-ID") == "" || !strings.Contains(parsed.Header.Get("Content-Type"), "utf-8") {
		t.Fatalf("missing headers: %v", parsed.Header)
	}
}

func TestBuildMessageRejectsHeaderInjection(t *testing.T) {
	_, err := buildMessage("Shop <no-reply@shop.test>", model.EmailMessage{
		To: "ada@example.com", Subject: "Hi\r\nBcc: victim@example.com", Text: "x",
	}, time.Now())
	if !errors.Is(err, errHeaderInjection) {
		t.Fatalf("expected header injection to be rejected, got %v", err)
	}
}

func TestSMTPSenderRejectsInvalidRecipient(t *testing.T) {
	sender := &SMTPSender{Host: "127.0.0.1", Port: 1, From: "no-reply@shop.test"}
	if err := sender.Send(context.Background(), model.EmailMessage{To: "not an address"}); err == nil {
		t.Fatal("expected an invalid recipient to fail before dialing")
	}
}

type fakeSMTPMessage struct {
	from string
	to   string
	data string
}

type fakeSMTP struct {
	port     int
	messages chan fakeSMTPMessage
}

// startFakeSMTP accepts one session speaking the minimal SMTP subset the
// sender uses (no STARTTLS or AUTH offered).
func startFakeSMTP(t *testing.T) *fakeSMTP {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = listener.Close() })
	server := &fakeSMTP{
		port:     listener.Addr().(*net.TCPAddr).Port,
		messages: make(chan fakeSMTPMessage, 1),
	}
	go func() {
		conn, err := listener.Accept()
		if err != nil {
			return
		}
		defer conn.Close()
		text := textproto.NewConn(conn)
		reply := func(line string) { _ = text.PrintfLine("%s", line) }
		reply("220 fake.smtp ESMTP")
		var message fakeSMTPMessage
		for {
			line, err := text.ReadLine()
			if err != nil {
				return
			}
			command := strings.ToUpper(line)
			switch {
			case strings.HasPrefix(command, "EHLO"), strings.HasPrefix(command, "HELO"):
				reply("250 fake.smtp")
			case strings.HasPrefix(command, "MAIL FROM:"):
				message.from = strings.Trim(line[len("MAIL FROM:"):], "<> ")
				reply("250 OK")
			case strings.HasPrefix(command, "RCPT TO:"):
				message.to = strings.Trim(line[len("RCPT TO:"):], "<> ")
				reply("250 OK")
			case command == "DATA":
				reply("354 end with <CRLF>.<CRLF>")
				data, err := io.ReadAll(text.DotReader())
				if err != nil {
					return
				}
				message.data = string(data)
				reply("250 queued as " + strconv.Itoa(len(data)))
				server.messages <- message
			case command == "QUIT":
				reply("221 bye")
				return
			default:
				reply("502 not implemented")
			}
		}
	}()
	return server
}
