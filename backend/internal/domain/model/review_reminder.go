package model

// NotificationTypeReviewReminder asks a customer, some days after delivery,
// to review what they bought. The review_reminders preference switches it off
// altogether, not only its push.
const NotificationTypeReviewReminder = "review_reminder"

// ReviewReminderWaiting marks a delivered order whose reminder is not decided
// yet. Orders delivered before reminders existed never carry it.
const ReviewReminderWaiting = "waiting"
