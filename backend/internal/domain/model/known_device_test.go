package model

import (
	"fmt"
	"testing"
	"time"
)

func TestRememberDevice(t *testing.T) {
	now := time.Date(2026, 12, 25, 12, 0, 0, 0, time.UTC)
	known, isNew, changed := RememberDevice(nil, "Pixel 10", now)
	if isNew || !changed || len(known) != 1 {
		t.Fatalf("first device: %+v new %v changed %v", known, isNew, changed)
	}
	if _, isNew, changed = RememberDevice(known, "Pixel 10", now.Add(time.Hour)); isNew || changed {
		t.Fatalf("same device within the day: new %v changed %v", isNew, changed)
	}
	known, isNew, _ = RememberDevice(known, "Chrome, Windows", now.Add(time.Hour))
	if !isNew || known[0].Device != "Chrome, Windows" {
		t.Fatalf("second device: %+v new %v", known, isNew)
	}
	known, isNew, changed = RememberDevice(known, "Pixel 10", now.Add(48*time.Hour))
	if isNew || !changed || len(known) != 2 || known[0].Device != "Pixel 10" {
		t.Fatalf("known device days later: %+v new %v changed %v", known, isNew, changed)
	}
	for i := range MaxKnownDevices + 5 {
		known, _, _ = RememberDevice(known, fmt.Sprint("Phone ", i), now.Add(49*time.Hour))
	}
	if len(known) != MaxKnownDevices {
		t.Fatalf("%d devices remembered", len(known))
	}
}

func TestPlainDeviceNameCarriesNoLink(t *testing.T) {
	tests := map[string]string{
		"SM-S938B":                       "SM-S938B",
		"Chrome, Windows":                "Chrome, Windows",
		"มือถือของแม่":                   "มือถือของแม่",
		"https://evil.example/login now": "https evil example login now",
		"<b>Pixel</b>\n":                 "b Pixel b",
	}
	for name, want := range tests {
		if got := PlainDeviceName(name); got != want {
			t.Errorf("PlainDeviceName(%q) = %q, want %q", name, got, want)
		}
	}
}
