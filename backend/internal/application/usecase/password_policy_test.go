package usecase

import (
	"errors"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
)

func TestValidatePassword(t *testing.T) {
	tests := []struct {
		name     string
		password string
		valid    bool
	}{
		{name: "legacy lowercase and digits", password: "abc12345", valid: true},
		{name: "upper case and symbols", password: "Str0ng-Pass!", valid: true},
		{name: "spaces allowed", password: "my pass 2026", valid: true},
		{name: "thai letters counted as characters", password: "รหัสผ่าน12", valid: true},
		{name: "exactly 72 bytes", password: strings.Repeat("a", 71) + "1", valid: true},
		{name: "too short", password: "abc1234", valid: false},
		{name: "letters only", password: "onlyletters", valid: false},
		{name: "digits only", password: "1234567890", valid: false},
		{name: "empty", password: "", valid: false},
		{name: "over bcrypt limit", password: strings.Repeat("a", 72) + "1", valid: false},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := ValidatePassword(tt.password)
			if tt.valid && err != nil {
				t.Fatalf("expected %q to be valid, got %v", tt.password, err)
			}
			if !tt.valid && !errors.Is(err, domain.ErrWeakPassword) {
				t.Fatalf("expected ErrWeakPassword for %q, got %v", tt.password, err)
			}
		})
	}
}
