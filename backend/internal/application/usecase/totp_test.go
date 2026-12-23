package usecase

import (
	"testing"
	"time"
)

// The SHA-1 vectors of RFC 6238, appendix B, cut to the usual six digits.
func TestTOTPMatchesTheStandard(t *testing.T) {
	secret := []byte("12345678901234567890")
	for unix, want := range map[int64]string{
		59: "287082", 1111111109: "081804", 1111111111: "050471",
		1234567890: "005924", 2000000000: "279037", 20000000000: "353130",
	} {
		if got := totpCode(secret, unix/totpStepSeconds); got != want {
			t.Errorf("code at %d = %s, want %s", unix, got, want)
		}
	}
}

func TestTOTPAllowsOneStepOfClockDrift(t *testing.T) {
	secret, now := []byte("12345678901234567890"), time.Unix(1111111111, 0)
	step := now.Unix() / totpStepSeconds
	for offset, want := range map[int64]bool{-2: false, -1: true, 0: true, 1: true, 2: false} {
		got, ok := matchTOTP(secret, totpCode(secret, step+offset), now)
		if ok != want || ok && got != step+offset {
			t.Errorf("offset %d: step=%d ok=%v", offset, got, ok)
		}
	}
}
