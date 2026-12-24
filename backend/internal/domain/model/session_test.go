package model

import (
	"strings"
	"testing"
)

func TestDeviceName(t *testing.T) {
	for _, test := range []struct{ name, agent, want string }{
		{"Google Pixel 10 Pro XL", "Dart/3.14 (dart:io)", "Google Pixel 10 Pro XL"},
		{" a\tb\r\n c ", "", "a b c"},
		{strings.Repeat("ก", 80), "", strings.Repeat("ก", 60)},
		{"", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Safari/537.36", "Chrome, Windows"},
		{"", "Mozilla/5.0 (Windows NT 10.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Safari/537.36 Edg/140.0", "Edge, Windows"},
		{"", "Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X) AppleWebKit/605 Version/19.0 Mobile Safari/604.1", "Safari, iPhone"},
		{"", "Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0", "Firefox, Linux"},
		{"", "Dart/3.14 (dart:io)", ""},
		{"", "", ""},
	} {
		if got := DeviceName(test.name, test.agent); got != test.want {
			t.Errorf("DeviceName(%q, %q) = %q, want %q", test.name, test.agent, got, test.want)
		}
	}
}
