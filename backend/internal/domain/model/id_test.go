package model

import (
	"encoding/json"
	"errors"
	"testing"
)

func TestIDRoundTrip(t *testing.T) {
	t.Parallel()

	id := NewID()
	if len(id.Hex()) != 24 {
		t.Fatalf("NewID length = %d, want 24", len(id.Hex()))
	}
	parsed, err := IDFromHex(id.Hex())
	if err != nil {
		t.Fatalf("IDFromHex() error = %v", err)
	}
	if parsed != id {
		t.Fatalf("IDFromHex() = %q, want %q", parsed, id)
	}
	if id.IsZero() {
		t.Fatal("NewID() returned zero ID")
	}
}

func TestNewIDPreservesObjectIDOrdering(t *testing.T) {
	t.Parallel()

	first := NewID()
	second := NewID()
	if first >= second {
		t.Fatalf("NewID() ordering: first %q, second %q", first, second)
	}
}

func TestIDFromHexNormalizesCase(t *testing.T) {
	t.Parallel()

	id, err := IDFromHex("ABCDEF0123456789ABCDEF01")
	if err != nil {
		t.Fatalf("IDFromHex() error = %v", err)
	}
	if id != "abcdef0123456789abcdef01" {
		t.Fatalf("IDFromHex() = %q", id)
	}
}

func TestIDFromHexRejectsInvalidValues(t *testing.T) {
	t.Parallel()

	for _, value := range []string{"", "short", "zzzzzzzzzzzzzzzzzzzzzzzz"} {
		if _, err := IDFromHex(value); !errors.Is(err, ErrInvalidID) {
			t.Errorf("IDFromHex(%q) error = %v, want ErrInvalidID", value, err)
		}
	}
}

func TestIDJSONContractRemainsAHexString(t *testing.T) {
	t.Parallel()

	id := ID("0123456789abcdef01234567")
	encoded, err := json.Marshal(struct {
		ID ID `json:"id"`
	}{ID: id})
	if err != nil {
		t.Fatalf("json.Marshal() error = %v", err)
	}
	if string(encoded) != `{"id":"0123456789abcdef01234567"}` {
		t.Fatalf("json.Marshal() = %s", encoded)
	}
}
