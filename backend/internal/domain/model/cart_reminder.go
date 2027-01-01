package model

// NotificationTypeCartReminder reminds a customer of what was left in the
// cart. Its Data holds "product_id", "product_name" and "more" (how many other
// products can still be bought).
const NotificationTypeCartReminder = "cart_reminder"

// CartReminderWaiting marks a cart with items whose reminder is not decided
// yet. Every change to the cart starts the wait again.
const CartReminderWaiting = "waiting"
