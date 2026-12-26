package model

import (
	"strings"
	"unicode"
	"unicode/utf8"
)

// OrderNoteMaxLength bounds what a customer writes to a shop with an order.
const OrderNoteMaxLength = 300

// OrderNotes are the customer's notes of one checkout, by the shop they are
// for.
type OrderNotes map[ID]string

// OrderNoteRequest is the note for one shop of a checkout.
type OrderNoteRequest struct {
	SellerID string `json:"seller_id"`
	Note     string `json:"note"`
}

// NormalizeOrderNote puts a note on one line without control characters. It
// reports whether the note may be stored; an empty one is no note.
func NormalizeOrderNote(note string) (string, bool) {
	note = strings.Join(strings.Fields(strings.Map(func(char rune) rune {
		if unicode.IsControl(char) {
			return ' '
		}
		return char
	}, note)), " ")
	return note, utf8.RuneCountInString(note) <= OrderNoteMaxLength
}
