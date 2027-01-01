// Package httpx centralizes the HTTP error envelope so every endpoint fails the
// same way.
//
// The `error` field stays a top-level value for backward compatibility with the
// existing Flutter client (which reads `data['error']`). Two fields are added:
//   - `code`: a stable machine-readable identifier so the client and log-based
//     alerting can branch on it instead of parsing human-facing message text.
//   - `request_id`: the correlation id, so a user-reported failure maps directly
//     to its server-side log lines.
package httpx

import (
	"net/http"

	"ecommerce/backend/internal/platform/observability"
	"github.com/gin-gonic/gin"
)

// Stable, machine-readable error codes.
const (
	CodeBadRequest   = "bad_request"
	CodeUnauthorized = "unauthorized"
	CodeForbidden    = "forbidden"
	CodeNotFound     = "not_found"
	CodeConflict     = "conflict"
	CodeValidation   = "validation_error"
	CodeInternal     = "internal_error"
	CodeRateLimited  = "rate_limited"
	// A request body over the server's limit (REQUEST_BODY_LIMIT_BYTES).
	CodePayloadTooLarge = "payload_too_large"
	// The instance is at its in-flight request limit; retry after Retry-After.
	CodeOverloaded = "overloaded"
	// CodeDeliveryAddressRequired tells clients to send the customer to the
	// address book instead of showing a generic checkout failure.
	CodeDeliveryAddressRequired = "delivery_address_required"
	// CodeEmailNotVerified asks clients to run email verification first.
	CodeEmailNotVerified = "email_not_verified"
	// Account deletion refusals clients explain instead of a generic conflict.
	CodeAccountHasOpenActivity = "account_has_open_activity"
	CodeSellerAccountDeletion  = "seller_account_deletion"
	// Unpaid-order refusals: the order already left pending payment, or the
	// provider is processing a payment that can no longer be cancelled.
	CodeOrderNotPending = "order_not_pending"
	// CodeAddressChangeClosed: the shop has started packing the order.
	CodeOrderCancelClosed   = "order_cancel_closed"
	CodeOrderNotShipped     = "order_not_shipped"
	CodeAddressChangeClosed = "address_change_closed"
	CodePaymentInProgress   = "payment_in_progress"
	// Two-step sign-in: a code is needed, or the given one was refused.
	CodeTwoFactorRequired = "two_factor_required"
	CodeTwoFactorInvalid  = "two_factor_invalid"
	// A retried checkout whose orders were cancelled or expired.
	CodeCheckoutClosed = "checkout_closed"
	// The payment provider is failing and not being called for a short while.
	CodePaymentProviderUnavailable = "payment_provider_unavailable"
	// Image upload refusals clients explain: a file over the size limit, and
	// an inline data URL sent where an uploaded image reference is required.
	CodeImageTooLarge = "image_too_large"
	CodeInlineImage   = "inline_image_not_allowed"
	// A review named photos that are not its uploads, or more than 3.
	CodeInvalidReviewPhoto = "invalid_review_photo"
	// A restock alert was requested for a product that can be bought now.
	CodeProductInStock = "product_in_stock"
	// CodeSavedItemsFull refuses one more line on the saved-for-later list.
	CodeSavedItemsFull = "saved_items_full"
	// Product question refusals clients explain.
	CodeOwnReviewVote        = "own_review_vote"
	CodeInvalidCancelReason  = "invalid_cancel_reason"
	CodeInvalidOrderNote     = "invalid_order_note"
	CodeInvalidReviewReply   = "invalid_review_reply"
	CodeInvalidQuestion      = "invalid_question"
	CodeOwnProductQuestion   = "own_product_question"
	CodeTooManyOpenQuestions = "too_many_open_questions"
	// Flash sale refusals clients explain.
	CodeInvalidPushToken = "invalid_push_token"
	// Payout refusals clients explain.
	CodeInvalidPayout        = "invalid_payout"
	CodeInvalidPayoutAccount = "invalid_payout_account"
	CodePayoutExceedsBalance = "payout_exceeds_balance"
	CodePayoutAccountMissing = "payout_account_missing"
	CodeInvalidFlashSale     = "invalid_flash_sale"
	CodeFlashSaleOverlap     = "flash_sale_overlap"
	CodeFlashSaleLimit       = "flash_sale_limit"
	CodeFlashSaleFinished    = "flash_sale_closed"
	// Content report refusals clients explain.
	CodeInvalidReport   = "invalid_report"
	CodeOwnContent      = "own_content"
	CodeAlreadyReported = "already_reported"
	// The CodeImport codes refuse a whole file of products.
	CodeImportUnreadable  = "import_unreadable"
	CodeImportEmpty       = "import_empty"
	CodeImportColumns     = "import_columns"
	CodeImportTooManyRows = "import_too_many_rows"
	// CodeInvalidSalesRange refuses a malformed or too long sales report range.
	CodeInvalidSalesRange = "invalid_sales_range"
	// CodeReceiptUnavailable refuses a receipt for an unpaid order.
	CodeReceiptUnavailable = "receipt_unavailable"
	// CodePackingSlipUnavailable refuses a slip for an order without a parcel.
	CodePackingSlipUnavailable = "packing_slip_unavailable"
	// CodeOrderExportTooLarge refuses a date range with too many orders.
	CodeOrderExportTooLarge = "order_export_too_large"
	// Shop staff refusals.
	CodeInvalidStaff    = "invalid_staff"
	CodeStaffExists     = "staff_exists"
	CodeStaffLimit      = "staff_limit"
	CodeStaffNotAllowed = "staff_not_allowed"
	CodeStaffPermission = "staff_permission_required"
	// Product category refusals.
	CodeInvalidCategories = "invalid_categories"
	CodeCategoriesChanged = "categories_changed"
	CodeCategoryInUse     = "category_in_use"
	// Chat refusals.
	CodeInvalidChatMessage = "invalid_chat_message"
	CodeOwnShopChat        = "own_shop_chat"
	CodeShopOnHoliday      = "shop_on_holiday"
	CodeInvalidShopHoliday = "invalid_shop_holiday"
	CodeInvalidPublishTime = "invalid_publish_time"
	CodeVoucherWalletFull  = "voucher_wallet_full"
	CodeChatBlocked        = "chat_blocked"
	// Return refusals.
	CodeInvalidReturn      = "invalid_return"
	CodeReturnIneligible   = "return_ineligible"
	CodeReturnExists       = "return_exists"
	CodeReturnStateChanged = "return_state_changed"
	CodeReturnPhotosFull   = "return_photos_full"
	CodeRestockUnavailable = "restock_unavailable"
	CodeAlreadyRestocked   = "already_restocked"
	// Admin access management refusals.
	CodeInvalidAdminAccess = "invalid_admin_access"
	CodeOwnAdminAccess     = "own_admin_access"
	CodeNotAnAdmin         = "not_an_admin"
	CodeAdminAccessChanged = "admin_access_changed"
)

// Error writes a consistent single-message error response.
func Error(c *gin.Context, status int, code, message string) {
	c.JSON(status, gin.H{
		"error":      message,
		"code":       code,
		"request_id": c.GetString("request_id"),
		"trace_id":   observability.TraceID(c.Request.Context()),
	})
}

// ValidationError preserves the field -> message map shape the register form
// consumes, augmented with a code and correlation id.
func ValidationError(c *gin.Context, fields map[string]string) {
	c.JSON(http.StatusBadRequest, gin.H{
		"error":      fields,
		"code":       CodeValidation,
		"request_id": c.GetString("request_id"),
		"trace_id":   observability.TraceID(c.Request.Context()),
	})
}
