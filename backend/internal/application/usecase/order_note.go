package usecase

import (
	"sort"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// canonicalOrderNotes tidies the notes of a checkout and drops empty ones.
func canonicalOrderNotes(notes model.OrderNotes) (model.OrderNotes, error) {
	tidy := make(model.OrderNotes, len(notes))
	for sellerID, note := range notes {
		note, ok := model.NormalizeOrderNote(note)
		if !ok {
			return nil, domain.ErrInvalidOrderNote
		}
		if note != "" {
			tidy[sellerID] = note
		}
	}
	return tidy, nil
}

// withNotesFingerprint adds the notes to a checkout fingerprint, so reusing an
// idempotency key with another note is a conflict instead of a replay that
// loses the note. Without notes the fingerprint stays as it was.
func withNotesFingerprint(fingerprint string, notes model.OrderNotes) string {
	if len(notes) == 0 {
		return fingerprint
	}
	parts := make([]string, 0, len(notes))
	for sellerID, note := range notes {
		parts = append(parts, sellerID.Hex()+"="+note)
	}
	sort.Strings(parts)
	return hashFingerprint(fingerprint + ":notes:" + strings.Join(parts, "\n"))
}
