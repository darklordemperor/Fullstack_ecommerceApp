package usecase

import (
	"math"
	"testing"
)

func TestBahtToSatangUsesExactMinorUnits(t *testing.T) {
	got, err := bahtToSatang(450.50)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if got != 45050 {
		t.Fatalf("expected 45050 satang, got %d", got)
	}
}

func TestBahtToSatangRejectsMoreThanTwoDecimals(t *testing.T) {
	if _, err := bahtToSatang(10.001); err == nil {
		t.Fatal("expected fractional-satang price to be rejected")
	}
}

func TestBahtToSatangRejectsNonFiniteAndOverflowValues(t *testing.T) {
	for _, value := range []float64{math.NaN(), math.Inf(1), math.Inf(-1), 1e39} {
		if _, err := bahtToSatang(value); err == nil {
			t.Fatalf("expected %v to be rejected", value)
		}
	}
}
