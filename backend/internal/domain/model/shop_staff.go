package model

import (
	"slices"
	"time"
)

// What a shop's owner can let staff do. Payouts, sales figures, coupons, flash
// sales, the shop profile and the staff list always stay with the owner.
const (
	// StaffProducts covers products, stock and product files.
	StaffProducts = "products"
	// StaffOrders covers orders, packing slips and returns.
	StaffOrders = "orders"
	// StaffCustomers covers chats, questions and reviews.
	StaffCustomers = "customers"
)

const (
	StaffInvited = "invited"
	StaffActive  = "active"
	// ShopStaffMax counts invitations too.
	ShopStaffMax = 20
	// StaffActivityRetention is how long a shop's staff log is kept.
	StaffActivityRetention = 90 * 24 * time.Hour
	// NotificationTypeStaffInvitation asks a user to work for a shop.
	NotificationTypeStaffInvitation = "staff_invitation"
)

// ShopStaff is a person who may work for a shop with their own account. The
// owner invites an email address; UserID and Name are set once the person
// with that confirmed address accepts.
type ShopStaff struct {
	ID          ID         `json:"id"`
	ShopID      ID         `json:"shop_id"`
	ShopName    string     `json:"shop_name"`
	UserID      ID         `json:"-"`
	Name        string     `json:"name"`
	Email       string     `json:"email"`
	Permissions []string   `json:"permissions"`
	Status      string     `json:"status"`
	InvitedAt   time.Time  `json:"invited_at"`
	JoinedAt    *time.Time `json:"joined_at,omitempty"`
}

// May reports whether the owner allowed permission.
func (s *ShopStaff) May(permission string) bool {
	return slices.Contains(s.Permissions, permission)
}

// ShopStaffInvite is what the owner sends to invite someone.
type ShopStaffInvite struct {
	Email       string   `json:"email"`
	Permissions []string `json:"permissions"`
}

// ShopWork is what a user sees of the shops they work for or are invited to.
type ShopWork struct {
	// Membership is the shop the user works for; null for none.
	Membership  *ShopStaff  `json:"membership"`
	Invitations []ShopStaff `json:"invitations"`
}

// ShopStaffActivity is one thing a staff member did for the shop.
type ShopStaffActivity struct {
	ID     ID     `json:"id"`
	ShopID ID     `json:"-"`
	UserID ID     `json:"-"`
	Name   string `json:"name"`
	Action string `json:"action"`
	// TargetID is the order, product or other record; empty when there is none.
	TargetID  string    `json:"target_id"`
	CreatedAt time.Time `json:"created_at"`
}
