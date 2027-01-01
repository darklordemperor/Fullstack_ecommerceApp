// Package domain holds the enterprise-wide business contracts: the entity
// persistence ports (interfaces the usecase layer depends on) and the sentinel
// business errors. It is the innermost layer — it must not import gin, HTTP, or
// any delivery concern, so business rules stay independent of how the app is
// exposed or where data is stored.
package domain

import "errors"

// Sentinel business errors. The usecase layer returns these; the delivery layer
// (HTTP handlers) maps them to status codes with errors.Is, so status decisions
// live in one place instead of being scattered as string comparisons.
var (
	ErrEmailAlreadyExists  = errors.New("email already registered")
	ErrEmailUnchanged      = errors.New("choose an address the account does not use yet")
	ErrInvalidCredentials  = errors.New("invalid email or password")
	ErrInvalidRefreshToken = errors.New("invalid or expired refresh token")
	ErrAccountBanned       = errors.New("this account has been banned")
	ErrNotFound            = errors.New("resource not found")
	ErrForbidden           = errors.New("not allowed to perform this action")
	ErrInvalidAdminAccount = errors.New("admin account data is invalid")
	ErrInvalidAdminQuery   = errors.New("admin query filter is invalid")

	// Account security
	ErrWeakPassword = errors.New("password must be 8-72 characters and include a letter and a number")
	// ErrTwoFactorRequired answers a right password alone when the account
	// also needs a code.
	ErrTwoFactorRequired = errors.New("enter the code from your authenticator app")
	ErrTwoFactorInvalid  = errors.New("the code is wrong, expired or was already used")
	ErrTwoFactorAttempts = errors.New("too many codes were tried; wait 15 minutes")
	ErrTwoFactorEnabled  = errors.New("two-step sign-in is already on")

	ErrCurrentPasswordIncorrect = errors.New("current password is incorrect")
	ErrPasswordUnchanged        = errors.New("new password must be different from the current password")

	// Emailed account codes
	ErrInvalidAccountCode      = errors.New("code is invalid or expired")
	ErrAccountCodeRecentlySent = errors.New("a code was sent recently; wait a minute before requesting another")
	ErrEmailNotVerified        = errors.New("verify your email address first")

	// Consent
	ErrPrivacyPolicyNotAccepted = errors.New("accept the current privacy policy")
	ErrInvalidConsent           = errors.New("send accept_privacy_policy_version or marketing")

	// Images
	ErrInvalidImage  = errors.New("upload a JPEG, PNG or WebP image")
	ErrImageTooLarge = errors.New("the image is too large")
	ErrInlineImage   = errors.New("upload images first; inline data URLs are not accepted")
	ErrImageStorage  = errors.New("image storage is unavailable")

	// Account deletion
	ErrAccountHasOpenActivity = errors.New("finish or cancel open orders and refund requests before deleting the account")
	ErrSellerAccountDeletion  = errors.New("seller accounts are closed through support")
	ErrAdminAccountDeletion   = errors.New("admin accounts cannot be deleted from the app")

	// Address book
	ErrInvalidAddress          = errors.New("address data is invalid")
	ErrAddressNotFound         = errors.New("address not found")
	ErrOrderCancelClosed       = errors.New("only a paid order that is not shipped yet can be cancelled")
	ErrOrderNotShipped         = errors.New("the shop has not shipped this order")
	ErrAddressChangeClosed     = errors.New("the shop is already preparing this order")
	ErrAddressBookFull         = errors.New("address book is full")
	ErrAddressBookChanged      = errors.New("address book changed at the same time; please retry")
	ErrDeliveryAddressRequired = errors.New("add a delivery address before checkout")

	// Product
	ErrProductNotOwned = errors.New("product not found or not owned by seller")
	ErrInvalidProduct  = errors.New("product or variant data is invalid")
	// Files of products that cannot be used as a whole.
	ErrImportUnreadable  = errors.New("the file is not a CSV file in UTF-8")
	ErrImportEmpty       = errors.New("the file has no products")
	ErrImportColumns     = errors.New("the first line must name the columns name, description, category, price and stock")
	ErrImportTooManyRows = errors.New("a file may hold at most 200 products and 1 MB")
	ErrShipColumns       = errors.New("the first line must name the columns order_id, carrier and tracking_number")
	ErrShipTooManyOrders = errors.New("at most 200 orders can be shipped at once")
	ErrUpdateColumns     = errors.New("the first line must have the titles of the downloaded file")
	ErrUpdateTooManyRows = errors.New("a file may hold at most 1000 products and variants, and 1 MB")
	ErrVariantRequired   = errors.New("select a product variant")
	ErrVariantNotFound   = errors.New("product variant is unavailable")
	ErrProductInStock    = errors.New("the product is in stock; restock alerts are for sold-out products")

	ErrOwnReviewVote        = errors.New("you cannot vote on your own review or on reviews of your products")
	ErrInvalidCancelReason  = errors.New("unknown reason for cancelling an order")
	ErrInvalidOrderNote     = errors.New("a note to the shop has at most 300 characters")
	ErrInvalidReviewReply   = errors.New("replies are 2-1000 characters")
	ErrInvalidQuestion      = errors.New("questions are 10-500 characters and answers 2-1000 characters")
	ErrOwnProductQuestion   = errors.New("sellers cannot ask about their own products")
	ErrTooManyOpenQuestions = errors.New("wait for the seller to answer your earlier questions on this product")

	// Flash sales
	ErrInvalidFlashSale  = errors.New("flash sales take 5-90% off for 15 minutes to 7 days, starting within 30 days, with 1-10000 units and 1-10 per customer")
	ErrFlashSaleOverlap  = errors.New("this product already has a flash sale in that time")
	ErrFlashSaleLimit    = errors.New("the flash sale cannot sell you that many: lower the quantity")
	ErrFlashSaleFinished = errors.New("this flash sale has already ended or been cancelled")

	// Push notifications
	ErrInvalidPushToken = errors.New("push tokens need a token and a platform of android, ios or web")
	// ErrPushTokenRejected is returned by a PushSender when the provider says
	// the device token is no longer valid; the token is then forgotten.
	ErrPushTokenRejected = errors.New("push token rejected by the provider")

	// Payouts
	ErrInvalidPayout        = errors.New("payouts need an amount above zero and a transfer reference of 3-100 characters")
	ErrInvalidPayoutAccount = errors.New("payout accounts need a bank and account name of 2-80 characters and an account number of 6-20 digits")
	ErrPayoutExceedsBalance = errors.New("the payout is more than the seller's available balance")
	ErrPayoutAccountMissing = errors.New("the seller has not added a payout account")

	// Content reports
	ErrInvalidReport   = errors.New("reports need a review or question, a reason (spam, offensive, off_topic, personal_info or other) and a note of at most 500 characters (10 or more for other)")
	ErrOwnContent      = errors.New("you cannot report your own review or question")
	ErrAlreadyReported = errors.New("you already reported this")

	// Sales report
	ErrInvalidSalesRange = errors.New("sales reports take from and to as YYYY-MM-DD Bangkok dates, from on or before to, at most 366 days")

	// Receipts
	ErrReceiptUnavailable = errors.New("a receipt is available once the order is paid")
	// Seller order files
	ErrPackingSlipUnavailable = errors.New("a packing slip is available for paid orders that were not cancelled or refunded")
	ErrOrderExportTooLarge    = errors.New("too many orders for one file; choose fewer days")

	// Returns
	ErrInvalidReturn      = errors.New("a return needs kind refund or exchange, a reason, and a note of at most 500 characters (\"other\" needs at least 10)")
	ErrReturnIneligible   = errors.New("only a paid order delivered in the last 14 days, without a refund request, can be returned")
	ErrReturnExists       = errors.New("this order already has a return request")
	ErrReturnPhotosFull   = errors.New("a return has at most 3 photos")
	ErrReturnStateChanged = errors.New("this return is not in a state that allows that; reload it")
	// ErrRestockUnavailable: only a refund return the shop received can go
	// back into stock, and only when its order has reservation records.
	ErrRestockUnavailable = errors.New("this return cannot be put back into stock")
	ErrAlreadyRestocked   = errors.New("this return is already back in stock")

	// Shop staff
	ErrInvalidStaff    = errors.New("send another person's email address and at least one of products, orders and customers")
	ErrStaffExists     = errors.New("this address is already invited or works for the shop")
	ErrStaffLimit      = errors.New("a shop can have at most 20 staff, invitations included")
	ErrStaffNotAllowed = errors.New("sellers, administrators and people who already work for a shop cannot join another one")

	// Product categories
	ErrInvalidCategories = errors.New("send 1-30 categories, each with an English and a Thai name of 1-40 characters that no other one uses")
	ErrCategoriesChanged = errors.New("someone else changed the categories; reload them")
	// ErrInvalidBanners and ErrBannersChanged are about the home page.
	ErrInvalidBanners = errors.New("send up to 10 banners, each with an English and a Thai title of 1-60 characters, texts of up to 140, an uploaded picture, an existing product, shop or category to open, and an end after the start")
	ErrBannersChanged = errors.New("someone else changed the banners; reload them")
	ErrCategoryInUse  = errors.New("products still use this category; it can be renamed but not removed")

	// Chat
	ErrInvalidChatMessage = errors.New("messages are 1-1000 characters")
	ErrOwnShopChat        = errors.New("you cannot start a chat with your own shop")
	ErrChatBlocked        = errors.New("this chat is blocked; nobody can write in it")

	// Admin access management
	ErrInvalidAdminAccess = errors.New("admin access changes need access admin, admin_manager or none, a reason of 10-500 characters and your current password")
	ErrOwnAdminAccess     = errors.New("another admin manager must change your own admin access")
	ErrNotAnAdmin         = errors.New("this account is not an admin; create admin accounts instead")
	ErrAdminAccessChanged = errors.New("this admin's access changed at the same time; reload and try again")

	ErrInvalidStockAlert = errors.New("the low-stock limit must be from 1 to 9999")
	// ErrInvalidQuickReplies refuses the whole list; nothing is saved.
	ErrInvalidQuickReplies = errors.New("save at most 20 quick replies of 1 to 300 characters")

	// ErrInvalidShopSections refuses the whole arrangement; nothing is saved.
	ErrInvalidShopSections  = errors.New("a shop page has at most 10 featured products and 10 sections with different names of up to 40 characters and up to 30 products")
	ErrInvalidChatAutoReply = errors.New("an automatic answer needs a text of up to 300 characters and opening hours from HH:MM to a later HH:MM")

	// Cart / checkout
	ErrCartEmpty               = errors.New("cart is empty")
	ErrCartChanged             = errors.New("the cart was changed at the same time, try again")
	ErrCartItemNotFound        = errors.New("cart item not found")
	ErrSavedItemsFull          = errors.New("the saved list is full")
	ErrNoItemsSelected         = errors.New("select at least one cart item")
	ErrProductUnavailable      = errors.New("one product in your cart is no longer available")
	ErrInsufficientStock       = errors.New("quantity is greater than available stock")
	ErrIdempotencyConflict     = errors.New("idempotency key was already used for a different checkout")
	ErrStockReservationExpired = errors.New("checkout inventory reservation has expired")
	ErrStockReservationState   = errors.New("checkout inventory reservation state changed")
	// ErrShopOnHoliday refuses a checkout with products of a closed shop.
	ErrShopOnHoliday      = errors.New("this shop is on holiday and takes no orders until it is back")
	ErrInvalidShopHoliday = errors.New("the return date must be from tomorrow to 90 days ahead, and the message at most 200 characters")
	// ErrVoucherWalletFull refuses to save another voucher.
	ErrVoucherWalletFull = errors.New("you saved the most vouchers possible; take one out first")
	// ErrInvalidShopNews refuses a text that is too short or too long, and
	// ErrShopNewsLimit one more in the same week.
	ErrInvalidShopNews = errors.New("shop news needs 5 to 300 characters")
	ErrShopNewsLimit   = errors.New("a shop can send 2 messages in 7 days")
	// ErrInvalidQuantityDiscount refuses a quantity discount.
	ErrInvalidQuantityDiscount = errors.New("a quantity discount needs 2 to 100 units and 1 to 90 percent")
	// ErrInvalidProductBulkChange refuses a change of several products.
	ErrInvalidProductBulkChange = errors.New("choose 1 to 100 products and either hide, show or move them to a category of the shop")
	// ErrInvalidProductDetails refuses specifications or a size table.
	ErrInvalidProductDetails = errors.New("specifications need different names of up to 40 characters with values of up to 120 (at most 20), and a size table 2 to 8 titled columns and up to 30 complete rows")
	// ErrPointsUnavailable refuses more points than the customer has or than
	// the checkout takes.
	ErrPointsUnavailable = errors.New("these points cannot be used for this checkout")
	// ErrInvalidBundle refuses a bundle, ErrBundleLimit one more.
	ErrInvalidBundle = errors.New("a bundle needs a name of up to 60 characters, 2 to 5 of your products and 1 to 90 percent")
	ErrBundleLimit   = errors.New("a shop can offer 20 bundles at a time")
	// ErrInvalidPublishTime refuses a product schedule.
	ErrInvalidPublishTime = errors.New("the time a product goes on sale must be in the future, at most 90 days ahead")
	// ErrCheckoutClosed answers a retried checkout whose orders were
	// cancelled or expired: it can never be paid, so buying needs a new key.
	ErrCheckoutClosed = errors.New("this checkout was cancelled or has expired; start a new one")
	// ErrOrderNotPending refuses cancel or pay-again for an order that is no
	// longer awaiting payment (paid, cancelled or expired).
	ErrOrderNotPending = errors.New("order is no longer awaiting payment")
	// ErrPaymentInProgress refuses a cancel while the provider is processing
	// or has completed the payment; its webhook decides the order.
	ErrPaymentInProgress = errors.New("payment is already being processed")

	// Growth
	ErrReviewNotVerified         = errors.New("only customers with a delivered purchase can review this product")
	ErrInvalidReviewPhoto        = errors.New("attach at most 3 photos uploaded for this review")
	ErrCouponInvalid             = errors.New("coupon is invalid or unavailable")
	ErrCouponUsed                = errors.New("coupon usage limit has been reached")
	ErrInvalidSellerProfile      = errors.New("seller profile data is invalid")
	ErrRefundIneligible          = errors.New("order is not eligible for a refund request")
	ErrRefundExists              = errors.New("a refund request already exists for this order")
	ErrInvalidRefundStatus       = errors.New("invalid refund status transition")
	ErrRefundProviderMismatch    = errors.New("refund provider event does not match request")
	ErrRefundProviderUnavailable = errors.New("refund provider is unavailable")
	// ErrPaymentProviderUnavailable: the payment provider has been failing and
	// is not called for a short while (circuit open); retry shortly.
	ErrPaymentProviderUnavailable = errors.New("payment provider is temporarily unavailable; please retry shortly")
	ErrInvalidTicketStatus        = errors.New("invalid support ticket status")
)
