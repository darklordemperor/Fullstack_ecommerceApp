package model

import "strings"

// UserStatusFilter narrows the admin user list before it is paged.
type UserStatusFilter string

const (
	UserStatusAll    UserStatusFilter = ""
	UserStatusActive UserStatusFilter = "active"
	UserStatusBanned UserStatusFilter = "banned"
	UserStatusAdmin  UserStatusFilter = "admin"
)

// ParseUserStatusFilter reads a requested status, case-insensitively. An
// empty value and "all" both mean every account; anything else unknown is
// rejected.
func ParseUserStatusFilter(raw string) (UserStatusFilter, bool) {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case "", "all":
		return UserStatusAll, true
	case string(UserStatusActive):
		return UserStatusActive, true
	case string(UserStatusBanned):
		return UserStatusBanned, true
	case string(UserStatusAdmin):
		return UserStatusAdmin, true
	}
	return UserStatusAll, false
}

// UserListFilter is what the admin user list is narrowed by.
type UserListFilter struct {
	Search string
	Status UserStatusFilter
}
