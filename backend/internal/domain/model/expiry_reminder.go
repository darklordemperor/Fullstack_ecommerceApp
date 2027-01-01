package model

import "time"

// Reminders of what a customer is about to lose, once per voucher and once
// per group of points.
const (
	NotificationTypePointsExpiring   = "points_expiring"
	NotificationTypeVouchersExpiring = "vouchers_expiring"
)

const (
	// PointsReminderLead is how long before points expire the customer hears
	// of it; everything that expires within PointsReminderSpan is named at
	// once, so that weekly orders do not mean weekly reminders.
	PointsReminderLead = 14 * 24 * time.Hour
	PointsReminderSpan = 30 * 24 * time.Hour
	// VoucherReminderLead is how long before its end a saved voucher is named.
	VoucherReminderLead = 2 * 24 * time.Hour
	// VoucherReminderRest leaves out vouchers saved just now.
	VoucherReminderRest = 24 * time.Hour
)
