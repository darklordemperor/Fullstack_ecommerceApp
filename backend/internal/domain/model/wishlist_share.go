package model

import "time"

// WishlistShare lets anyone with its link see the products on a customer's
// wishlist, never whose it is.
type WishlistShare struct {
	// Code is the secret part of the link: 32 random hex characters. Sharing
	// again after switching it off makes another one.
	Code      string    `json:"code"`
	CreatedAt time.Time `json:"created_at"`
}
