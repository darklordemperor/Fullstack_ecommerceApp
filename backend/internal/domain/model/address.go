package model

import (
	"strings"
	"time"
)

// MaxAddresses bounds a customer's address book, which is embedded in the
// user record.
const MaxAddresses = 10

// Address is one entry in a customer's address book.
//
// Entries created through the address-book API carry every structured field.
// Entries converted from the legacy single free-text address (migration v17 or
// a legacy profile edit) keep that text in Line1 and have no phone or
// structured location; NeedsReview reports them so clients can ask the
// customer to complete the entry.
type Address struct {
	ID            ID        `json:"id"`
	RecipientName string    `json:"recipient_name"`
	Phone         string    `json:"phone"`
	Line1         string    `json:"line1"`
	Line2         string    `json:"line2,omitempty"`
	Subdistrict   string    `json:"subdistrict,omitempty"`
	District      string    `json:"district,omitempty"`
	Province      string    `json:"province,omitempty"`
	PostalCode    string    `json:"postal_code,omitempty"`
	IsDefault     bool      `json:"is_default"`
	NeedsReview   bool      `json:"needs_review"`
	CreatedAt     time.Time `json:"created_at"`
	UpdatedAt     time.Time `json:"updated_at"`
}

// AddressRequest is the create/update body for an address-book entry.
type AddressRequest struct {
	RecipientName string `json:"recipient_name"`
	Phone         string `json:"phone"`
	Line1         string `json:"line1"`
	Line2         string `json:"line2"`
	Subdistrict   string `json:"subdistrict"`
	District      string `json:"district"`
	Province      string `json:"province"`
	PostalCode    string `json:"postal_code"`
	IsDefault     bool   `json:"is_default"`
}

// ShippingAddress is the immutable delivery snapshot copied onto an order at
// checkout, so later address-book edits never change an existing order.
type ShippingAddress struct {
	AddressID     ID     `json:"address_id,omitempty"`
	RecipientName string `json:"recipient_name"`
	Phone         string `json:"phone,omitempty"`
	Line1         string `json:"line1"`
	Line2         string `json:"line2,omitempty"`
	Subdistrict   string `json:"subdistrict,omitempty"`
	District      string `json:"district,omitempty"`
	Province      string `json:"province,omitempty"`
	PostalCode    string `json:"postal_code,omitempty"`
}

// Complete reports whether every field a courier needs is present.
func (a Address) Complete() bool {
	return a.RecipientName != "" && a.Phone != "" && a.Line1 != "" &&
		a.Subdistrict != "" && a.District != "" && a.Province != "" && a.PostalCode != ""
}

// Formatted renders the location (without recipient or phone) as one line,
// the shape of the legacy free-text address.
func (a Address) Formatted() string {
	return formatLocation(a.Line1, a.Line2, a.Subdistrict, a.District, a.Province, a.PostalCode)
}

// Snapshot copies the entry into an order's delivery snapshot.
func (a Address) Snapshot() ShippingAddress {
	return ShippingAddress{
		AddressID: a.ID, RecipientName: a.RecipientName, Phone: a.Phone,
		Line1: a.Line1, Line2: a.Line2, Subdistrict: a.Subdistrict,
		District: a.District, Province: a.Province, PostalCode: a.PostalCode,
	}
}

// Formatted renders the snapshot location as one line.
func (s ShippingAddress) Formatted() string {
	return formatLocation(s.Line1, s.Line2, s.Subdistrict, s.District, s.Province, s.PostalCode)
}

func formatLocation(line1, line2, subdistrict, district, province, postalCode string) string {
	parts := make([]string, 0, 5)
	for _, part := range []string{line1, line2, subdistrict, district} {
		if part = strings.TrimSpace(part); part != "" {
			parts = append(parts, part)
		}
	}
	last := strings.TrimSpace(strings.TrimSpace(province) + " " + strings.TrimSpace(postalCode))
	if last != "" {
		parts = append(parts, last)
	}
	return strings.Join(parts, ", ")
}
