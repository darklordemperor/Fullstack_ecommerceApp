package domain

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// UserRepository is the persistence port for user data. The usecase layer
// depends on this interface, never on the concrete MongoDB implementation, so
// business logic can be unit-tested with a fake and the datastore can be
// swapped without touching business rules.
type UserRepository interface {
	Create(ctx context.Context, user *model.User) error
	FindByEmail(ctx context.Context, email string) (*model.User, error)
	FindByID(ctx context.Context, id model.ID) (*model.User, error)
	FindAll(ctx context.Context) ([]model.User, error)
	Page(ctx context.Context, page model.PageRequest, filter model.UserListFilter) ([]model.User, model.PageMeta, error)
	SetBanned(ctx context.Context, id model.ID, banned bool) error
	UpdateProfile(ctx context.Context, id model.ID, req model.UpdateProfileRequest) error
	ApplySeller(ctx context.Context, id model.ID, req model.SellerApplyRequest) error
	ApproveSeller(ctx context.Context, id model.ID) error
	// UpdatePassword stores a new password hash and when it changed. It
	// returns ErrNotFound when the user does not exist.
	UpdatePassword(ctx context.Context, id model.ID, passwordHash string, changedAt time.Time) error
	// MarkEmailVerified records that the user proved control of their email.
	MarkEmailVerified(ctx context.Context, id model.ID, verifiedAt time.Time) error
}

// EmailChangeRepository moves an account to another address.
type EmailChangeRepository interface {
	// ChangeEmail replaces from with to, which counts as confirmed. It returns
	// ErrEmailAlreadyExists when another account has it by now, and ErrNotFound
	// when the account is gone or no longer uses from.
	ChangeEmail(ctx context.Context, id model.ID, from, to string, at time.Time) error
}

// AdminAccessRepository changes a user's roles for admin access management.
type AdminAccessRepository interface {
	// ReplaceRoles sets the user's roles to `to` only while they are still
	// exactly `from`, so two managers changing the same admin cannot both
	// apply a decision based on what they read. False means they changed.
	ReplaceRoles(ctx context.Context, id model.ID, from, to []string) (bool, error)
}

// ChatRepository stores customer-shop conversations and their messages.
type ChatRepository interface {
	// OpenConversation returns the conversation between the customer and the
	// shop, creating it from draft when there is none.
	OpenConversation(ctx context.Context, draft *model.Conversation) (*model.Conversation, error)
	FindConversation(ctx context.Context, id model.ID) (*model.Conversation, error)
	// AddMessage stores the message, makes it the conversation's last one
	// and counts it unread for the other side, returning that side's unread
	// count after the message. Callers run it in a transaction. A blocked
	// conversation is ErrChatBlocked.
	AddMessage(ctx context.Context, message *model.ChatMessage, preview string) (int, error)
	// AddAutomaticMessage stores the shop's automatic answer unless the
	// conversation is blocked or got one after since; false means it did not.
	// It is neither the last message nor unread: the customer's message still
	// waits for a person. Callers run it in a transaction.
	AddAutomaticMessage(ctx context.Context, message *model.ChatMessage, since time.Time) (bool, error)
	// MarkRead clears one side's unread count.
	MarkRead(ctx context.Context, conversationID model.ID, side string) error
	// PageConversations lists a customer's (side customer) or a shop's (side
	// seller) conversations, most recent activity first.
	PageConversations(ctx context.Context, side string, userID model.ID, page model.PageRequest) ([]model.Conversation, model.PageMeta, error)
	// PageMessages returns up to limit messages before the given message
	// (newest when nil), oldest first, and whether older ones exist.
	PageMessages(ctx context.Context, conversationID model.ID, before *model.ID, limit int) ([]model.ChatMessage, bool, error)
	// UnreadTotal sums one side's unread counts across its conversations.
	UnreadTotal(ctx context.Context, side string, userID model.ID) (int, error)
	FindMessage(ctx context.Context, id model.ID) (*model.ChatMessage, error)
	// Block marks an unblocked conversation blocked by side; Unblock lifts a
	// block that side placed. False means the state was different.
	Block(ctx context.Context, conversationID model.ID, side string) (bool, error)
	Unblock(ctx context.Context, conversationID model.ID, side string) (bool, error)
	// RemoveMessage empties a reported message for an admin; false means it
	// was missing or already removed.
	RemoveMessage(ctx context.Context, id model.ID) (bool, error)
}

// AccountCodeRepository stores emailed one-time codes, one per user and
// purpose. Guesses are bounded by ClaimAttempt, which counts an attempt
// atomically before the code is compared, so concurrent guesses cannot
// exceed the limit; Consume deletes the code so it works only once.
type AccountCodeRepository interface {
	// Replace stores a new code for the user and purpose, discarding any
	// previous one and its attempt count.
	Replace(ctx context.Context, code *model.AccountCode) error
	Find(ctx context.Context, userID model.ID, purpose string) (*model.AccountCode, error)
	// ClaimAttempt counts one attempt while the code is unexpired and under
	// maxAttempts. It returns false when the code is expired, used up or gone.
	ClaimAttempt(ctx context.Context, id model.ID, maxAttempts int, now time.Time) (bool, error)
	// Consume deletes the code; false means another request already used it.
	Consume(ctx context.Context, id model.ID) (bool, error)
}

// TwoFactorRepository keeps administrators' two-step sign-in. The boolean
// results are false when the condition did not hold, so concurrent requests
// cannot use a code twice.
type TwoFactorRepository interface {
	Find(ctx context.Context, userID model.ID) (*model.TwoFactor, error)
	SavePending(ctx context.Context, userID model.ID, secret string) error
	// Enable makes the pending secret the active one if it is still pending.
	Enable(ctx context.Context, userID model.ID, pending string, step int64, recoveryHashes []string, now time.Time) (bool, error)
	// ClaimAttempt counts one attempt, at most maxAttempts per window. An
	// accepted code starts the count again.
	ClaimAttempt(ctx context.Context, userID model.ID, maxAttempts int, window time.Duration, now time.Time) (bool, error)
	AcceptStep(ctx context.Context, userID model.ID, step int64) (bool, error)
	UseRecoveryCode(ctx context.Context, userID model.ID, hash string) (bool, error)
	Delete(ctx context.Context, userID model.ID) error
}

// AccountErasureRepository removes a deleted account's personal data across
// collections. Callers run it inside a transaction so the account is either
// fully erased or untouched.
type AccountErasureRepository interface {
	// EraseAccount anonymizes the user record (making sign-in impossible),
	// deletes sessions, codes, cart, wishlist, recently viewed, follows and
	// notifications (keeping wishlist and follower counters consistent), and
	// anonymizes the customer on retained orders and reviews.
	EraseAccount(ctx context.Context, userID model.ID, at time.Time, unusablePasswordHash string) error
	// ReviewPhotoURLs lists the photos on the user's reviews, read before
	// erasure (which removes them) so their files can be deleted after it.
	ReviewPhotoURLs(ctx context.Context, userID model.ID) ([]string, error)
	// ReviewPhotosInUse reports which of urls another review still shows:
	// keys are content hashes, so two reviews can share one file.
	ReviewPhotosInUse(ctx context.Context, urls []string) (map[string]bool, error)
	// PrivatePhotoURLs lists the photos in the user's returns, support requests and chats (both sides), read
	// before erasure like the review photos.
	PrivatePhotoURLs(ctx context.Context, userID model.ID) ([]string, error)
}

// ConsentRepository records consents embedded in the user record.
type ConsentRepository interface {
	// SetConsent stores consent as the current state of its purpose,
	// replacing an earlier one for the same purpose without touching others.
	SetConsent(ctx context.Context, userID model.ID, consent model.Consent) error
}

// PersonalDataReader reads a user's engagement data for a data export.
type PersonalDataReader interface {
	// PersonalActivity returns the user's reviews, wishlist, recently viewed
	// products, follows and notifications, oldest first.
	PersonalActivity(ctx context.Context, userID model.ID) (*model.PersonalActivity, error)
}

// EmailSender delivers transactional email (SMTP in production, a logger in
// development).
type EmailSender interface {
	Send(ctx context.Context, message model.EmailMessage) error
}

// AddressBookRepository persists the address book embedded in a user record.
// Reads go through UserRepository.FindByID, which returns the book with the
// user. The book is read, changed in the use case and written back whole.
type AddressBookRepository interface {
	// SaveAddresses replaces the book and the legacy single-address mirror,
	// but only while the user record still has expectedUpdatedAt. It returns
	// false, with no error, when another write changed the record first, so
	// the caller can reload and retry instead of losing that write.
	SaveAddresses(
		ctx context.Context,
		userID model.ID,
		expectedUpdatedAt time.Time,
		addresses []model.Address,
		legacyAddress string,
		now time.Time,
	) (bool, error)
}

// ProductRepository is the persistence port for products.
type ProductRepository interface {
	Create(ctx context.Context, product *model.Product) error
	FindPage(ctx context.Context, query model.ProductQuery) (*model.ProductPage, error)
	FindAllAdmin(ctx context.Context) ([]model.Product, error)
	PageAdmin(ctx context.Context, page model.PageRequest, search string) ([]model.Product, model.PageMeta, error)
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
	FindBySeller(ctx context.Context, sellerID model.ID) ([]model.Product, error)
	PageBySeller(ctx context.Context, sellerID model.ID, page model.PageRequest) ([]model.Product, model.PageMeta, error)
	Update(ctx context.Context, id, sellerID model.ID, product model.Product) (bool, error)
	// SetHidden takes a product off the shop, until publishAt if that is set,
	// or puts it back. It is false when the seller has no such product.
	SetHidden(ctx context.Context, id, sellerID model.ID, hidden bool, publishAt *time.Time) (bool, error)
	// ChangeMany hides, shows or moves the seller's products to a category.
	ChangeMany(ctx context.Context, ids []model.ID, sellerID model.ID, change model.ProductBulkChange) error
	// SetQuantityDiscount stores or, with nil, removes the discount. It is
	// false when the seller has no such product.
	SetQuantityDiscount(ctx context.Context, id, sellerID model.ID, discount *model.QuantityDiscount) (bool, error)
	Delete(ctx context.Context, id, sellerID model.ID) (bool, error)
	DeleteAny(ctx context.Context, id model.ID) (bool, error)
	ReserveStock(ctx context.Context, id model.ID, variantID string, quantity int) (bool, error)
	RestoreStock(ctx context.Context, id model.ID, variantID string, quantity int) error
	UpdateRating(ctx context.Context, id model.ID, summary model.ReviewSummary) error
	IncrementWishlist(ctx context.Context, id model.ID, delta int64) error
	IncrementUniqueViews(ctx context.Context, id model.ID, delta int64) error
	CountBySeller(ctx context.Context, sellerID model.ID, lowStockThreshold int) (int64, int64, error)
	CategoriesBySeller(ctx context.Context, sellerID model.ID) ([]string, error)
	RecordPaidSales(ctx context.Context, checkoutID model.ID, orderIDs []model.ID) error
}

// ScheduledProductRepository puts products on sale when their time has come.
type ScheduledProductRepository interface {
	// PublishDue shows the hidden product whose time came first and returns
	// it, or nil when none is due at now.
	PublishDue(ctx context.Context, now time.Time) (*model.Product, error)
}

// SearchSuggestionRepository finds names containing the text typed so far:
// those starting with it first, then the most popular.
type SearchSuggestionRepository interface {
	Products(ctx context.Context, text string, limit int) ([]model.ProductSuggestion, error)
	Shops(ctx context.Context, text string, limit int) ([]model.ShopSuggestion, error)
}

// ReviewReplyRepository keeps sellers' replies to reviews.
type ReviewReplyRepository interface {
	// PageForSeller lists reviews of the seller's products, newest first.
	PageForSeller(ctx context.Context, sellerID model.ID, unrepliedOnly bool, page model.PageRequest) ([]model.Review, model.PageMeta, error)
	// SetReply is false when the review is not on the seller's product.
	SetReply(ctx context.Context, reviewID, sellerID model.ID, reply string, at time.Time) (bool, error)
	// RemoveReply is false when the review has no reply.
	RemoveReply(ctx context.Context, reviewID model.ID) (bool, error)
}

// ParcelTracker asks carriers where parcels are.
type ParcelTracker interface {
	// Carriers are the names, as shown to sellers, it can ask.
	Carriers() []string
	// Track returns the steps a parcel has reached, oldest first.
	Track(ctx context.Context, parcel model.Parcel) ([]model.ParcelEvent, error)
}

// ParcelRepository keeps where the parcels of shipped orders are.
type ParcelRepository interface {
	// ClaimShippedParcel takes the shipped order of these carriers that was
	// checked longest ago, before the given time; nil when none is due.
	ClaimShippedParcel(ctx context.Context, carriers []string, checkedBefore time.Time) (*model.Order, error)
	// SaveParcelEvents replaces the steps of an order that is still shipped.
	SaveParcelEvents(ctx context.Context, orderID model.ID, events []model.ParcelEvent) error
}

// RecommendationRepository finds products worth suggesting.
type RecommendationRepository interface {
	// BoughtTogether returns products that several customers paid for in the
	// same checkouts as any of these, those of most customers first.
	BoughtTogether(ctx context.Context, productIDs []model.ID, limit int) ([]model.ID, error)
	// InCategory returns products in stock, best sellers first.
	InCategory(ctx context.Context, picks model.CategoryPicks) ([]model.ID, error)
}

// ProductImportRepository supports adding many products from a file.
type ProductImportRepository interface {
	// LockImports makes imports of one shop take turns: a second one conflicts
	// with a transaction that has called it, and starts again after it.
	LockImports(ctx context.Context, sellerID model.ID) error
	// NamesInShop returns those of the names that the shop's products use.
	NamesInShop(ctx context.Context, sellerID model.ID, names []string) ([]string, error)
}

// PaidSalesProjection moves recorded sales into the products' sold_count.
type PaidSalesProjection interface {
	PendingPaidSales(ctx context.Context, limit int) (model.PaidSales, error)
	ApplyPaidSales(ctx context.Context, sales model.PaidSales) (bool, error)
}

// SellerProfileRepository persists the public storefront projection and the
// follower graph. It deliberately never returns model.User.
type SellerProfileRepository interface {
	EnsureFromUser(ctx context.Context, user *model.User) (*model.SellerProfile, error)
	FindBySellerID(ctx context.Context, sellerID model.ID) (*model.SellerProfile, error)
	FindBySlug(ctx context.Context, slug string) (*model.SellerProfile, error)
	List(ctx context.Context, query model.SellerProfileQuery) (*model.SellerProfilePage, error)
	Update(ctx context.Context, sellerID model.ID, req model.SellerProfileRequest) error
	SetHoliday(ctx context.Context, sellerID model.ID, until, message string) error
	AddFollow(ctx context.Context, userID, sellerID model.ID) (bool, error)
	RemoveFollow(ctx context.Context, userID, sellerID model.ID) (bool, error)
	FollowStatus(ctx context.Context, userID, sellerID model.ID) (bool, bool, error)
	AdjustFollowerCount(ctx context.Context, sellerID model.ID, delta int64) error
	SetNotifications(ctx context.Context, userID, sellerID model.ID, enabled bool) (bool, error)
	ListFollowed(ctx context.Context, userID model.ID, page, limit int) (*model.FollowedSellerPage, error)
	ListFollowerIDs(ctx context.Context, sellerID, afterID model.ID, limit int) ([]model.ID, error)
	GrantFollowReward(ctx context.Context, reward model.SellerFollowReward) (bool, error)
	FindFollowReward(ctx context.Context, userID, sellerID model.ID) (*model.SellerFollowReward, error)
}

// CartRepository is the persistence port for shopping carts.
type CartRepository interface {
	Get(ctx context.Context, userID model.ID) (*model.Cart, error)
	// Save answers ErrCartChanged when the stored cart is newer than this one.
	Save(ctx context.Context, cart *model.Cart) error
}

// OrderRepository is the persistence port for orders.
type OrderRepository interface {
	CreateMany(ctx context.Context, orders []model.Order) error
	FindBySeller(ctx context.Context, sellerID model.ID) ([]model.Order, error)
	PageBySeller(ctx context.Context, sellerID model.ID, query model.OrderListQuery) ([]model.Order, model.PageMeta, error)
	FindByCustomer(ctx context.Context, customerID model.ID) ([]model.Order, error)
	PageByCustomer(ctx context.Context, customerID model.ID, query model.OrderListQuery) ([]model.Order, model.PageMeta, error)
	FindByCustomerAndID(ctx context.Context, customerID, orderID model.ID) (*model.Order, error)
	FindBySellerAndID(ctx context.Context, sellerID, orderID model.ID) (*model.Order, error)
	FindAll(ctx context.Context) ([]model.Order, error)
	Page(ctx context.Context, page model.PageRequest, search string) ([]model.Order, model.PageMeta, error)
	UpdatePaymentByIDs(ctx context.Context, ids []model.ID, provider, reference, paymentStatus, orderStatus string) error
	// CancelByIDs cancels unpaid orders whose payment failed or was given up;
	// an empty reason stores none.
	CancelByIDs(ctx context.Context, ids []model.ID, provider, reference, reason string) error
	MarkRefunded(ctx context.Context, orderID model.ID, paymentReference string) (bool, error)
	// MarkPartlyRefunded records a partial refund on a paid order, once; the
	// order keeps its status and payment status.
	MarkPartlyRefunded(ctx context.Context, orderID model.ID, paymentReference string, amountSatang, itemsSatang int64) (bool, error)
	UpdateFulfillment(
		ctx context.Context,
		orderID, sellerID model.ID,
		fromStatus, toStatus, carrier, tracking string,
	) (bool, error)
	// ChangeAddress stores another delivery address while the order still has
	// this status and the shop has not started packing.
	ChangeAddress(ctx context.Context, orderID, customerID model.ID, status string, address model.ShippingAddress) (bool, error)
	HasDeliveredProduct(ctx context.Context, customerID, productID model.ID) (bool, error)
	CountDeliveredByCustomer(ctx context.Context, customerID model.ID, since time.Time) (int64, error)
	SellerAnalytics(ctx context.Context, sellerID model.ID, from, to time.Time) (*model.SellerAnalytics, error)
	SellerPublicMetrics(ctx context.Context, sellerID model.ID) (*model.SellerPublicMetrics, error)
	// SellerLinesSold sums the units of each product and variant in the same
	// orders as SellerUnitsBought, for every product that sold.
	SellerLinesSold(ctx context.Context, sellerID model.ID, from, to time.Time) ([]model.SoldLine, error)
	// SellerUnitsBought sums the units of each product in the shop's orders
	// paid in [from, to), refunded ones included (a return does not unsell).
	SellerUnitsBought(ctx context.Context, sellerID model.ID, productIDs []model.ID, from, to time.Time) (map[model.ID]int64, error)
}

type CheckoutRequestRepository interface {
	Find(ctx context.Context, userID model.ID, key string) (*model.CheckoutRequest, error)
	FindByID(ctx context.Context, id model.ID) (*model.CheckoutRequest, error)
	FindByPaymentReference(ctx context.Context, reference string) (*model.CheckoutRequest, error)
	Create(ctx context.Context, request *model.CheckoutRequest) error
	SetPayment(ctx context.Context, id model.ID, provider, reference, clientSecret, status string) error
	SetPaymentStatus(ctx context.Context, id model.ID, status string) error
	TransitionPaymentStatus(ctx context.Context, id model.ID, from, to string) (bool, error)
}

type CheckoutStatusRepository interface {
	FindByOrder(
		ctx context.Context,
		customerID, orderID model.ID,
	) (*model.CheckoutRequest, error)
}

type StockReservationReader interface {
	FindByCheckout(ctx context.Context, checkoutID model.ID) ([]model.StockReservation, error)
}

type StockReservationRepository interface {
	CreateMany(ctx context.Context, reservations []model.StockReservation) error
	FindByCheckout(ctx context.Context, checkoutID model.ID) ([]model.StockReservation, error)
	TransitionCheckout(
		ctx context.Context,
		checkoutID model.ID,
		from, to, reason string,
		purgeAt time.Time,
	) (int64, error)
	FindExpiredCheckoutIDs(ctx context.Context, now time.Time, limit int) ([]model.ID, error)
}

type PaymentWebhookEventRepository interface {
	Record(ctx context.Context, event model.PaymentWebhookEvent) (bool, error)
}

type InventoryMovementRepository interface {
	AppendMany(ctx context.Context, movements []model.InventoryMovement) error
	PageBySeller(
		ctx context.Context,
		sellerID model.ID,
		page, limit int,
	) (*model.InventoryMovementPage, error)
}

type ReservationOperationsRepository interface {
	FindAdminIssues(
		ctx context.Context,
		now, stuckBefore time.Time,
		page, limit int,
	) (*model.AdminStockReservationPage, error)
}

type PaymentIntent struct {
	Reference    string
	ClientSecret string
	Status       string
}

type PaymentEvent struct {
	Reference    string
	Status       string
	AmountSatang int64
	Currency     string
}

const (
	ProviderWebhookKindPayment = "payment"
	ProviderWebhookKindRefund  = "refund"
)

type RefundEvent struct {
	RefundRequestID  string
	Reference        string
	PaymentReference string
	Status           string
	AmountSatang     int64
	Currency         string
	FailureReason    string
}

type ProviderWebhookEvent struct {
	ID      string
	Kind    string
	Payment *PaymentEvent
	Refund  *RefundEvent
}

type RefundResult struct {
	Reference        string
	PaymentReference string
	Status           string
	AmountSatang     int64
	Currency         string
	FailureReason    string
}

// ImageProcessor validates an upload and re-encodes it (stripping metadata
// such as location) at display and thumbnail size. It returns
// ErrInvalidImage for unsupported or malformed data and ErrImageTooLarge for
// oversized dimensions.
type ImageProcessor interface {
	Normalize(data []byte) (*model.ProcessedImage, error)
}

// FlashSaleRepository stores flash sales and the sale units each checkout
// claims. Claims run inside the checkout transaction; redeeming and
// releasing are idempotent per checkout.
type FlashSaleRepository interface {
	Create(ctx context.Context, sale *model.FlashSale) error
	FindByID(ctx context.Context, id model.ID) (*model.FlashSale, error)
	// HasOverlap reports a sale of the product, not cancelled, whose window
	// overlaps [startsAt, endsAt).
	HasOverlap(ctx context.Context, productID model.ID, startsAt, endsAt time.Time) (bool, error)
	// ActiveForProducts returns, per product, the sale running at now that
	// still has units.
	ActiveForProducts(ctx context.Context, productIDs []model.ID, now time.Time) (map[model.ID]model.FlashSale, error)
	// PageActive lists running sales with units left, ending soonest first.
	PageActive(ctx context.Context, now time.Time, page model.PageRequest) ([]model.FlashSale, model.PageMeta, error)
	PageBySeller(ctx context.Context, sellerID model.ID, page model.PageRequest) ([]model.FlashSale, model.PageMeta, error)
	// PageAdmin filters by status (all, scheduled, active, ended, cancelled).
	PageAdmin(ctx context.Context, status string, now time.Time, page model.PageRequest) ([]model.FlashSale, model.PageMeta, error)
	// Cancel stops a sale that has not ended. A zero sellerID cancels any
	// seller's sale (admin).
	Cancel(ctx context.Context, id, sellerID model.ID, now time.Time) (bool, error)
	// Claim takes sale units for a checkout when the sale is running, has
	// the units, and the customer stays within the per-customer limit.
	Claim(ctx context.Context, claim model.FlashSaleClaim, perCustomerLimit int, now time.Time) (bool, error)
	RedeemCheckout(ctx context.Context, checkoutID model.ID) error
	ReleaseCheckout(ctx context.Context, checkoutID model.ID) error
}

// ReturnRepository stores return and exchange requests, one per order.
type ReturnRepository interface {
	// Create reports false when the order already has a return.
	Create(ctx context.Context, request *model.ReturnRequest) (bool, error)
	FindByID(ctx context.Context, id model.ID) (*model.ReturnRequest, error)
	// Transition moves a return from one status to another with the given
	// field changes, only while it is still in from; false means it moved on.
	Transition(ctx context.Context, id model.ID, from, to string, set map[string]any) (bool, error)
	// AddPhoto attaches a photo while the shop has not decided and fewer than
	// model.ReturnMaxPhotos are there; false means neither holds any more.
	AddPhoto(ctx context.Context, id model.ID, photo model.ReviewPhoto) (bool, error)
	PageByCustomer(ctx context.Context, customerID model.ID, page model.PageRequest) ([]model.ReturnRequest, model.PageMeta, error)
	PageBySeller(ctx context.Context, sellerID model.ID, open bool, page model.PageRequest) ([]model.ReturnRequest, model.PageMeta, error)
	FindByCustomer(ctx context.Context, customerID model.ID) ([]model.ReturnRequest, error)
	// PageForAdmin lists every shop's returns for one admin filter
	// (model.ReturnFilter*): open ones oldest update first, the rest newest first.
	PageForAdmin(ctx context.Context, filter string, page model.PageRequest) ([]model.ReturnRequest, model.PageMeta, error)
	// MarkRestocked sets restocked_at on a received refund return that has
	// not been restocked; false means it was already (or is not eligible).
	MarkRestocked(ctx context.Context, id model.ID, at time.Time) (bool, error)
	// ReturnedUnitsBySeller counts returned units per product and reason for
	// returns (not declined or cancelled) of the shop's orders created in
	// [from, to).
	ReturnedUnitsBySeller(ctx context.Context, sellerID model.ID, from, to time.Time) ([]model.ProductReturnUnits, error)
}

// ChatEvents tells open chats that a conversation changed (a new message, a
// block or unblock, a removed message). Events carry nothing but the
// conversation: subscribers re-read it, so access rules stay in one place.
type ChatEvents interface {
	// Publish is best effort; a lost event only delays the next read.
	Publish(ctx context.Context, conversationID model.ID)
	// Subscribe returns a channel that receives after each change (several
	// changes may arrive as one) and closes when the server shuts down, and
	// a func that unsubscribes.
	Subscribe(ctx context.Context, conversationID model.ID) (<-chan struct{}, func())
}

// ChatStreamSlots caps how many chat event streams one account holds open.
// Acquire takes a slot (false when the account is at its cap); release gives
// it back and is safe to call once the stream ends.
type ChatStreamSlots interface {
	Acquire(ctx context.Context, userID model.ID) (release func(), ok bool)
}

// PushTokenRepository stores the devices registered for push. Save upserts
// by token, moving it to the account that registered it last.
type PushTokenRepository interface {
	Save(ctx context.Context, token *model.PushToken) error
	Delete(ctx context.Context, userID model.ID, token string) error
	DeleteToken(ctx context.Context, token string) error
	ListByUser(ctx context.Context, userID model.ID) ([]model.PushToken, error)
}

// NotificationPreferenceRepository stores which categories a customer wants
// pushed; Get returns the defaults until they change something.
type NotificationPreferenceRepository interface {
	Get(ctx context.Context, userID model.ID) (model.NotificationPreferences, error)
	Save(ctx context.Context, userID model.ID, prefs model.NotificationPreferences) error
}

// PushQueue hands stored notifications waiting for push to one worker at a
// time. Claim leases one until leaseUntil and counts the attempt.
type PushQueue interface {
	ClaimPush(ctx context.Context, now, leaseUntil time.Time) (*model.AppNotification, error)
	FinishPush(ctx context.Context, notificationID model.ID, state string) error
	RetryPush(ctx context.Context, notificationID model.ID, availableAt time.Time) error
}

// OrderEmailQueue hands stored notifications waiting to be mailed to one
// worker at a time, like PushQueue.
type OrderEmailQueue interface {
	ClaimOrderEmail(ctx context.Context, now, leaseUntil time.Time) (*model.AppNotification, error)
	FinishOrderEmail(ctx context.Context, notificationID model.ID, state string) error
	RetryOrderEmail(ctx context.Context, notificationID model.ID, availableAt time.Time) error
}

// PushSender delivers one message to one device, by registration token or
// installation ID (device.Kind). It returns ErrPushTokenRejected when the
// provider no longer knows the device.
type PushSender interface {
	Send(ctx context.Context, device model.PushToken, message model.PushMessage) error
}

// SellerLedgerRepository stores what the marketplace owes each seller. A
// sale and its refund reversal are stored once per order (Append reports a
// duplicate as false).
type SellerLedgerRepository interface {
	Append(ctx context.Context, entry *model.SellerLedgerEntry) (bool, error)
	FindSale(ctx context.Context, orderID model.ID) (*model.SellerLedgerEntry, error)
	Balance(ctx context.Context, sellerID model.ID, now time.Time) (model.SellerBalance, error)
	Page(ctx context.Context, sellerID model.ID, page model.PageRequest) ([]model.SellerLedgerEntry, model.PageMeta, error)
	// PageBalances lists sellers whose available balance is above zero,
	// largest first; names and accounts are filled in by the use case.
	PageBalances(ctx context.Context, now time.Time, page model.PageRequest) ([]model.SellerPayoutBalance, model.PageMeta, error)
	// LockSeller writes the seller's balance version inside a transaction,
	// so two concurrent payouts for one seller conflict.
	LockSeller(ctx context.Context, sellerID model.ID) error
}

// PayoutRepository records payouts admins made off-platform.
type PayoutRepository interface {
	Create(ctx context.Context, payout *model.SellerPayout) error
	// Page lists payouts newest first; a zero sellerID lists every seller's.
	Page(ctx context.Context, sellerID model.ID, page model.PageRequest) ([]model.SellerPayout, model.PageMeta, error)
}

// PayoutAccountRepository stores each seller's payout account, privately.
type PayoutAccountRepository interface {
	Get(ctx context.Context, sellerID model.ID) (*model.PayoutAccount, error)
	Save(ctx context.Context, account *model.PayoutAccount) error
	Has(ctx context.Context, sellerIDs []model.ID) (map[model.ID]bool, error)
}

// ReceiptRenderer turns a paid order into a printable receipt (PDF).
type ReceiptRenderer interface {
	RenderReceipt(receipt model.Receipt) ([]byte, error)
}

// PackingSlipRenderer turns an order into the sheet for its parcel (PDF).
type PackingSlipRenderer interface {
	RenderPackingSlip(slip model.PackingSlip) ([]byte, error)
}

// ShopStaffRepository stores who may work for a shop and what they did.
type ShopStaffRepository interface {
	// Invite returns ErrStaffExists when the shop already has the address.
	Invite(ctx context.Context, staff *model.ShopStaff) error
	List(ctx context.Context, shopID model.ID) ([]model.ShopStaff, error)
	// Working returns the shop the user works for; nil for none.
	Working(ctx context.Context, userID model.ID) (*model.ShopStaff, error)
	Invitations(ctx context.Context, email string) ([]model.ShopStaff, error)
	// Accept turns the invitation of email into the user's work; false when
	// there is none. ErrStaffNotAllowed when the user works elsewhere.
	Accept(ctx context.Context, id model.ID, user *model.User, at time.Time) (bool, error)
	SetPermissions(ctx context.Context, shopID, id model.ID, permissions []string) (bool, error)
	Remove(ctx context.Context, shopID, id model.ID) (bool, error)
	// Leave ends the user's work, or declines an invitation to their address.
	Leave(ctx context.Context, id model.ID, user *model.User) (bool, error)
	Record(ctx context.Context, activity *model.ShopStaffActivity) error
	Activity(ctx context.Context, shopID model.ID, page model.PageRequest) ([]model.ShopStaffActivity, model.PageMeta, error)
}

// ProductCategoryRepository stores the one list of product categories.
type ProductCategoryRepository interface {
	// Get returns the stored list, or the default one until there is any.
	Get(ctx context.Context) (model.ProductCategoryList, error)
	// Save stores items when the list still has the given version; false when
	// someone changed it since.
	Save(ctx context.Context, version int64, items []model.ProductCategory) (bool, error)
	// InUse reports whether any product, hidden ones included, has one of codes.
	InUse(ctx context.Context, codes []string) (bool, error)
}

// WishlistShareRepository keeps the links customers share a wishlist by.
type WishlistShareRepository interface {
	// Get returns nil when the customer does not share the wishlist.
	Get(ctx context.Context, owner model.ID) (*model.WishlistShare, error)
	// Owner is empty when no wishlist is shared by code.
	Owner(ctx context.Context, code string) (model.ID, error)
	// Start stores the share unless the customer has one.
	Start(ctx context.Context, owner model.ID, share model.WishlistShare) error
	Stop(ctx context.Context, owner model.ID) error
}

// HomeBannerRepository stores the one list of home page banners.
type HomeBannerRepository interface {
	Get(ctx context.Context) (model.HomeBannerList, error)
	// Save stores items when the list still has the given version; false when
	// someone changed it since.
	Save(ctx context.Context, version int64, items []model.HomeBanner) (bool, error)
	// Count adds one to each banner's totals.
	Count(ctx context.Context, views model.BannerViews) error
	Totals(ctx context.Context) (map[string]model.BannerTotals, error)
	// KeepTotals forgets the totals of every other banner.
	KeepTotals(ctx context.Context, ids []string) error
}

// ImageStore keeps uploaded files outside MongoDB. Keys are slash-separated
// paths; PublicURL turns a key into the reference clients render.
type ImageStore interface {
	Put(ctx context.Context, key, contentType string, data []byte) error
	// Delete removes a stored file; a missing file is not an error.
	Delete(ctx context.Context, key string) error
	PublicURL(key string) string
}

// LegacyImageRepository finds base64 data URLs still stored inline in
// documents (products, users, carts, orders, checkout receipts) and swaps
// them for stored-file references.
type LegacyImageRepository interface {
	// NextInlineImages returns up to limit distinct inline images, ignoring
	// the values in skip.
	NextInlineImages(ctx context.Context, limit int, skip map[string]bool) ([]string, error)
	// ReplaceInlineImage replaces every stored occurrence of inline with url
	// and reports how many documents changed.
	ReplaceInlineImage(ctx context.Context, inline, url string) (int64, error)
}

// ShippingRateReader returns the delivery rates of shops; shops without a
// rate are absent from the map and ship free.
type ShippingRateReader interface {
	ShippingRates(ctx context.Context, sellerIDs []model.ID) (map[model.ID]model.ShippingRate, error)
}

// PaymentIntentCanceller stops a provider payment that has not started, so
// an unpaid checkout can release its stock without a later charge.
type PaymentIntentCanceller interface {
	// CancelIntent returns nil when the intent is cancelled (now or before)
	// and ErrPaymentInProgress when the provider is processing or has
	// completed it.
	CancelIntent(ctx context.Context, reference string) error
}

type PaymentGateway interface {
	Provider() string
	PublishableKey() string
	IsMock() bool
	CreateIntent(ctx context.Context, amountSatang int64, checkoutID, idempotencyKey string) (*PaymentIntent, error)
	PaymentIntentCanceller
	// FindPayment asks the provider for a payment's outcome, in the form its
	// webhook would report it, or nil while there is none.
	FindPayment(ctx context.Context, reference string) (*PaymentEvent, error)
	ParseWebhook(payload []byte, signature string) (*ProviderWebhookEvent, error)
}

type RefundGateway interface {
	Provider() string
	CreateRefund(
		ctx context.Context,
		paymentReference string,
		amountSatang int64,
		refundRequestID, idempotencyKey string,
	) (*RefundResult, error)
	GetRefund(ctx context.Context, providerRefundID string) (*RefundResult, error)
}

type TransactionManager interface {
	WithinTransaction(ctx context.Context, fn func(context.Context) error) error
	// WithinTransactionThen is WithinTransaction for work others queue for: it
	// calls applied as soon as they can build on the changes, then waits, like
	// WithinTransaction, until the changes are safely stored. An error may come
	// before or after that call; success always means stored.
	WithinTransactionThen(ctx context.Context, fn func(context.Context) error, applied func()) error
}

// AdminOperationsRepository owns the bounded read models and immutable audit
// trail used by the web control desk.
type AdminOperationsRepository interface {
	PlatformStats(ctx context.Context) (*model.AdminPlatformStats, error)
	Summary(ctx context.Context) (*model.AdminOperationsSummary, error)
	OrderPage(ctx context.Context, query model.AdminOrderQuery) (*model.AdminOrderPage, error)
	FindCoupon(ctx context.Context, couponID model.ID) (*model.Coupon, error)
	CouponRedemptions(
		ctx context.Context,
		couponID model.ID,
		status string,
		page, limit int,
	) ([]model.AdminCouponRedemption, model.PageMeta, error)
	RecordAudit(ctx context.Context, entry *model.AdminAuditLog) error
	AuditPage(ctx context.Context, query model.AdminAuditQuery) (*model.AdminAuditPage, error)
}

// SalesReportRepository aggregates the admin sales dashboard. Every method
// buckets by Bangkok calendar day (model.SalesReportUTCOffset) within the
// UTC window and returns only days with activity, in date order.
type SalesReportRepository interface {
	// OrderSalesByDay sums orders whose payment succeeded (paid, or paid and
	// later refunded) by the day they were paid.
	OrderSalesByDay(ctx context.Context, window model.SalesWindow) ([]model.SalesOrderDay, error)
	// TopSellers ranks shops by the value of those orders.
	TopSellers(ctx context.Context, window model.SalesWindow, limit int) ([]model.SalesTopSeller, error)
	// TopProducts ranks products by line sales in those orders.
	TopProducts(ctx context.Context, window model.SalesWindow, limit int) ([]model.SalesTopProduct, error)
	// CancelledOrdersByDay counts orders cancelled before payment (customer
	// cancel, reservation expiry or failed payment) by the day it happened.
	CancelledOrdersByDay(ctx context.Context, window model.SalesWindow) ([]model.SalesCountDay, error)
	// CancelReasons counts the same orders by reason, the most common first.
	CancelReasons(ctx context.Context, window model.SalesWindow) ([]model.CancelReasonOrders, error)
	// Points sums loyalty points movements in the window, and what is left at
	// now.
	Points(ctx context.Context, window model.SalesWindow, now time.Time) (model.SalesPoints, error)
	// CompletedRefundsByDay sums completed refunds by completion day.
	CompletedRefundsByDay(ctx context.Context, window model.SalesWindow) ([]model.SalesRefundDay, error)
	// CommissionByDay sums payout ledger commission by the day it was booked.
	CommissionByDay(ctx context.Context, window model.SalesWindow) ([]model.SalesCommissionDay, error)
	// ShopReturns gives, per shop with any, the units of orders paid in the
	// window and how many of them came back in returns not declined or
	// cancelled. Rates and order are left to the caller.
	ShopReturns(ctx context.Context, window model.SalesWindow) ([]model.SalesShopReturns, error)
}

// ContentReportRepository stores user reports of reviews and questions.
type ContentReportRepository interface {
	// Create stores an open report; false when the reporter already
	// reported the item.
	Create(ctx context.Context, report *model.ContentReport) (bool, error)
	// Queue groups the reports with the filter status per item, most
	// reported first, then most recently reported.
	Queue(ctx context.Context, filter model.ReportQueueFilter, page model.PageRequest) ([]model.ReportGroup, model.PageMeta, error)
	// Resolve moves the item's open reports to status and returns how many.
	Resolve(ctx context.Context, targetType string, targetID model.ID, status string, admin model.ID, at time.Time) (int64, error)
	// ByReporter lists the user's reports, oldest first (data export).
	ByReporter(ctx context.Context, reporterID model.ID) ([]model.ContentReport, error)
}

type EngagementRepository interface {
	AddWishlist(ctx context.Context, entry *model.WishlistEntry) (bool, error)
	RemoveWishlist(ctx context.Context, userID, productID model.ID) (bool, error)
	IsWishlisted(ctx context.Context, userID, productID model.ID) (bool, error)
	WishlistProductIDs(ctx context.Context, userID model.ID, limit int) ([]model.ID, error)
	RecordView(ctx context.Context, entry *model.RecentlyViewedEntry) (bool, error)
	RecentProductIDs(ctx context.Context, userID model.ID, limit int) ([]model.ID, error)
	// ListWishlisterIDs pages, in user id order, the customers who
	// wishlisted the product.
	ListWishlisterIDs(ctx context.Context, productID, afterID model.ID, limit int) ([]model.ID, error)
	UpsertReview(ctx context.Context, review *model.Review) error
	ReviewPage(ctx context.Context, productID model.ID, query model.ReviewQuery) (*model.ReviewPage, error)
	ReviewSummary(ctx context.Context, productID model.ID) (model.ReviewSummary, error)
	FindReview(ctx context.Context, id model.ID) (*model.Review, error)
	DeleteReview(ctx context.Context, id model.ID) (bool, error)
	// RemoveReviewPhoto takes one photo off a review; false when the review
	// does not show it.
	RemoveReviewPhoto(ctx context.Context, id model.ID, url string) (bool, error)
}

// ReviewVoteRepository stores "helpful" votes and keeps each review's count in
// step with them; its writes belong in a transaction.
type ReviewVoteRepository interface {
	// Add stores the vote unless the user has voted already.
	Add(ctx context.Context, vote *model.ReviewVote) error
	Remove(ctx context.Context, reviewID, userID model.ID) error
	VotedIn(ctx context.Context, userID, productID model.ID) ([]model.ID, error)
}

type CouponRepository interface {
	Create(ctx context.Context, coupon *model.Coupon) error
	List(ctx context.Context, page, limit int) ([]model.Coupon, model.PageMeta, error)
	ListByOwner(ctx context.Context, ownerType string, ownerID model.ID, page, limit int) ([]model.Coupon, model.PageMeta, error)
	FindByID(ctx context.Context, id model.ID) (*model.Coupon, error)
	FindByCode(ctx context.Context, code string) (*model.Coupon, error)
	UpdateStatus(
		ctx context.Context,
		id model.ID,
		ownerID *model.ID,
		status string,
		active bool,
	) (*model.Coupon, error)
	UsageCount(ctx context.Context, couponID, userID model.ID) (int64, error)
	Reserve(
		ctx context.Context,
		coupon *model.Coupon,
		userID model.ID,
		checkoutKey string,
		discountSatang int64,
	) error
	RedeemCheckout(ctx context.Context, checkoutKey string) error
	ReleaseCheckout(ctx context.Context, checkoutKey string) error
	// GiveBack makes a redeemed coupon usable again once all orders of the
	// checkout that used it were cancelled by their shops; orders is how many
	// there are, orderID the one cancelled now.
	GiveBack(ctx context.Context, checkoutKey string, couponID, orderID model.ID, orders int) error
	ListPublicBySeller(ctx context.Context, sellerID model.ID, limit int) ([]model.ShopVoucher, error)
	FindActiveFollowReward(ctx context.Context, sellerID model.ID) (*model.Coupon, error)
	HasFollowReward(ctx context.Context, userID, couponID model.ID) (bool, error)
}

// CouponWalletRepository keeps the vouchers customers saved for later.
type CouponWalletRepository interface {
	// CountOthers counts the saved vouchers besides the given one.
	CountOthers(ctx context.Context, userID, couponID model.ID) (int64, error)
	// Save keeps a voucher; saving it again changes nothing.
	Save(ctx context.Context, userID model.ID, coupon *model.Coupon, at time.Time) error
	Remove(ctx context.Context, userID, couponID model.ID) error
	// List returns the saved vouchers and the rewards for following shops
	// that end after endedAfter.
	List(ctx context.Context, userID model.ID, endedAfter time.Time) ([]model.WalletCoupon, error)
}

// RestockAlertRepository stores back-in-stock subscriptions: one per
// customer and product.
type RestockAlertRepository interface {
	// Subscribe creates the alert or restarts a notified one as waiting with
	// a new SubscribedAt.
	Subscribe(ctx context.Context, alert *model.RestockAlert) error
	Unsubscribe(ctx context.Context, userID, productID model.ID) error
	Find(ctx context.Context, userID, productID model.ID) (*model.RestockAlert, error)
	// Due lists waiting alerts whose product has stock again, at most limit.
	// The stock check runs in the query, so products that stay sold out
	// never crowd out ones that came back.
	Due(ctx context.Context, limit int) ([]model.RestockAlert, error)
	// MarkNotified moves an alert to notified only while it is still waiting
	// in the cycle that started at subscribedAt.
	MarkNotified(ctx context.Context, id model.ID, subscribedAt, at time.Time) error
	DemandBySeller(ctx context.Context, sellerID model.ID, page model.PageRequest) ([]model.RestockDemand, model.PageMeta, error)
}

// StockAlertRepository stores sellers' low-stock limits: one per product.
type StockAlertRepository interface {
	// Set creates or changes the limit; what was already reported stays so.
	Set(ctx context.Context, alert *model.StockAlert) error
	Remove(ctx context.Context, sellerID, productID model.ID) error
	ListBySeller(ctx context.Context, sellerID model.ID) ([]model.StockAlert, error)
	// Changes lists alerts whose lines at or below the limit differ from the
	// ones handled before, at most limit.
	Changes(ctx context.Context, limit int) ([]model.LowStockChange, error)
	// MarkHandled records the change's low lines, only while nothing else was
	// recorded since it was read.
	MarkHandled(ctx context.Context, change model.LowStockChange) error
}

// ChatAutoReplyRepository stores what each shop answers while it is away.
type ChatAutoReplyRepository interface {
	// Get returns nil for a seller who saved none.
	Get(ctx context.Context, sellerID model.ID) (*model.ChatAutoReply, error)
	Save(ctx context.Context, sellerID model.ID, reply model.ChatAutoReply) error
}

// ShopSectionRepository stores how each shop arranges the top of its page.
type ShopSectionRepository interface {
	// Get returns empty lists for a seller who saved none.
	Get(ctx context.Context, sellerID model.ID) (model.ShopSections, error)
	Save(ctx context.Context, sellerID model.ID, sections model.ShopSections) error
}

// PointsRepository stores loyalty points. Everything that changes a
// customer's points runs in a transaction that locked the account first.
type PointsRepository interface {
	// Lock makes changes of the customer's points take turns and returns how
	// many points the customer owes.
	Lock(ctx context.Context, userID model.ID) (owed int, err error)
	Owed(ctx context.Context, userID model.ID) (int, error)
	SetOwed(ctx context.Context, userID model.ID, points int) error
	// OpenLots lists the lots with points left, the first to expire first.
	OpenLots(ctx context.Context, userID model.ID, now time.Time) ([]model.PointLot, error)
	// FindLots reads the lots in the order of OpenLots; missing ones are left out.
	FindLots(ctx context.Context, ids []model.ID) ([]model.PointLot, error)
	FindOrderLot(ctx context.Context, orderID model.ID, kind string) (*model.PointLot, error)
	// SaveLots writes all lots in one command; none is fine.
	SaveLots(ctx context.Context, lots ...model.PointLot) error
	FindSpend(ctx context.Context, checkoutID model.ID) (*model.PointSpend, error)
	SaveSpend(ctx context.Context, spend model.PointSpend) error
	AddEntry(ctx context.Context, entry model.PointEntry) error
	// Entries lists the newest movements first; limit 0 means all.
	Entries(ctx context.Context, userID model.ID, limit int) ([]model.PointEntry, error)
	// DueOrders lists the orders whose points are to be worked out.
	DueOrders(ctx context.Context, now time.Time, limit int) ([]model.ID, error)
	// SetOrderDue says when to look at the order again; nil means never.
	SetOrderDue(ctx context.Context, orderID model.ID, at *time.Time) error
	// HasOpenClaim says whether a return or refund of the order is undecided.
	HasOpenClaim(ctx context.Context, orderID model.ID) (bool, error)
}

// ProductBundleRepository stores what shops sell together for less.
type ProductBundleRepository interface {
	Create(ctx context.Context, bundle *model.ProductBundle) error
	// BySeller lists the shop's bundles, newest first.
	BySeller(ctx context.Context, sellerID model.ID) ([]model.ProductBundle, error)
	CountBySeller(ctx context.Context, sellerID model.ID) (int64, error)
	// WithProducts lists the bundles any of the products belongs to.
	WithProducts(ctx context.Context, productIDs []model.ID) ([]model.ProductBundle, error)
	// Delete returns false when the shop has no such bundle.
	Delete(ctx context.Context, id, sellerID model.ID) (bool, error)
}

// QuickReplyRepository stores the short answers each shop reuses in chats.
type QuickReplyRepository interface {
	// Get returns an empty list for a seller who saved none.
	Get(ctx context.Context, sellerID model.ID) ([]string, error)
	Save(ctx context.Context, sellerID model.ID, texts []string) error
}

// ProductQuestionRepository stores public product questions and answers.
type ProductQuestionRepository interface {
	Create(ctx context.Context, question *model.ProductQuestion) error
	FindByID(ctx context.Context, id model.ID) (*model.ProductQuestion, error)
	// CountOpenByAsker counts the customer's unanswered questions on a product.
	CountOpenByAsker(ctx context.Context, customerID, productID model.ID) (int64, error)
	PageForProduct(ctx context.Context, productID model.ID, page model.PageRequest) ([]model.ProductQuestion, model.PageMeta, error)
	// PageForSeller lists questions on the seller's products, unanswered first.
	PageForSeller(ctx context.Context, sellerID model.ID, unansweredOnly bool, page model.PageRequest) ([]model.ProductQuestion, model.PageMeta, error)
	// Answer sets the answer only when the seller owns the question's product;
	// false means no such question for this seller.
	Answer(ctx context.Context, id, sellerID model.ID, answer string, at time.Time) (bool, error)
	PageAdmin(ctx context.Context, search string, page model.PageRequest) ([]model.ProductQuestion, model.PageMeta, error)
	Delete(ctx context.Context, id model.ID) (bool, error)
}

// ShopNewsRepository keeps the messages shops send to their followers.
type ShopNewsRepository interface {
	// Lock makes two messages of one shop sent at once wait for each other,
	// inside a transaction, so that both count towards the limit.
	Lock(ctx context.Context, sellerID model.ID) error
	CountSince(ctx context.Context, sellerID model.ID, since time.Time) (int, error)
	Create(ctx context.Context, news *model.ShopNews) error
	FindByID(ctx context.Context, id model.ID) (*model.ShopNews, error)
	// Latest leaves removed news out.
	Latest(ctx context.Context, sellerID model.ID, limit int) ([]model.ShopNews, error)
	Remove(ctx context.Context, id model.ID, at time.Time) (bool, error)
	// DeleteNotifications takes removed news out of the followers' inboxes.
	DeleteNotifications(ctx context.Context, id model.ID) error
}

type NotificationRepository interface {
	CreateMany(ctx context.Context, notifications []model.AppNotification) error
	List(ctx context.Context, userID model.ID, page, limit int, unreadOnly bool) (*model.NotificationPage, error)
	MarkRead(ctx context.Context, userID, notificationID model.ID) (bool, error)
	MarkAllRead(ctx context.Context, userID model.ID) error
}

type NotificationOutboxRepository interface {
	Enqueue(ctx context.Context, event *model.NotificationOutboxEvent) error
	Claim(ctx context.Context, workerID string, lease time.Duration) (*model.NotificationOutboxEvent, error)
	Complete(ctx context.Context, eventID model.ID, workerID string) error
	Fail(ctx context.Context, eventID model.ID, workerID, reason string, retryAt time.Time) error
	// DeadLetter stops retrying an event the worker holds; only an admin
	// replay makes it claimable again.
	DeadLetter(ctx context.Context, eventID model.ID, workerID, reason string) error
}

// NotificationOutboxAdminRepository lets admins inspect and replay outbox
// events that stopped being delivered.
type NotificationOutboxAdminRepository interface {
	// PageByStatus lists events in the given status (dead or failed),
	// most recently updated first.
	PageByStatus(ctx context.Context, status string, page model.PageRequest) (*model.AdminOutboxEventPage, error)
	// Replay makes a dead or failed event claimable now with its attempt
	// count reset. False means it was not dead or failed.
	Replay(ctx context.Context, eventID model.ID) (bool, error)
}

type SupportRepository interface {
	Create(ctx context.Context, ticket *model.SupportTicket) error
	FindByCustomer(ctx context.Context, customerID model.ID) ([]model.SupportTicket, error)
	PageByCustomer(ctx context.Context, customerID model.ID, page model.PageRequest) ([]model.SupportTicket, model.PageMeta, error)
	FindByID(ctx context.Context, id model.ID) (*model.SupportTicket, error)
	FindAll(ctx context.Context, status string, page, limit int) ([]model.SupportTicket, model.PageMeta, error)
	AddMessage(ctx context.Context, ticketID model.ID, message model.SupportMessage) (bool, error)
	UpdateStatus(ctx context.Context, ticketID model.ID, status, priority string) (bool, error)
}

type RefundRepository interface {
	Create(ctx context.Context, request *model.RefundRequest) error
	FindByID(ctx context.Context, id model.ID) (*model.RefundRequest, error)
	FindByOrder(ctx context.Context, orderID model.ID) (*model.RefundRequest, error)
	FindByCustomer(ctx context.Context, customerID model.ID) ([]model.RefundRequest, error)
	PageByCustomer(ctx context.Context, customerID model.ID, page model.PageRequest) ([]model.RefundRequest, model.PageMeta, error)
	FindAll(ctx context.Context, status string, page, limit int) ([]model.RefundRequest, model.PageMeta, error)
	// CountByCustomer leaves out the refunds of orders their shop cancelled.
	CountByCustomer(ctx context.Context, customerID model.ID, since time.Time) (int64, error)
	TransitionStatus(
		ctx context.Context,
		id model.ID,
		fromStatuses []string,
		status, resolution string,
	) (bool, error)
	SetProviderState(
		ctx context.Context,
		id model.ID,
		provider, providerRefundID, providerStatus, failureReason string,
		requestedAt time.Time,
	) (bool, error)
	TransitionProviderStatus(
		ctx context.Context,
		id model.ID,
		fromStatuses []string,
		status, providerStatus, failureReason string,
		completedAt *time.Time,
	) (bool, error)
	ClaimProviderReconciliation(
		ctx context.Context,
		workerID string,
		now time.Time,
		lease time.Duration,
	) (*model.RefundRequest, error)
	// ClaimSubmission leases a ByShop refund made after createdAfter that the
	// provider does not have yet; nil when there is none.
	ClaimSubmission(
		ctx context.Context,
		workerID string,
		now, createdAfter time.Time,
		lease time.Duration,
	) (*model.RefundRequest, error)
	ScheduleProviderReconciliation(
		ctx context.Context,
		id model.ID,
		workerID string,
		retryAt time.Time,
		reason string,
	) error
	RequestProviderReconciliation(ctx context.Context, id model.ID, now time.Time) (bool, error)
}

// SessionRepository lists and ends a user's sign-ins, one per device.
type SessionRepository interface {
	// Active returns the sessions that can still renew their tokens, latest
	// used first.
	Active(ctx context.Context, userID model.ID, now time.Time) ([]model.Session, error)
	// End removes the sessions' refresh and push tokens and has their access
	// tokens refused. It forgets sessions that ended before forgetBefore.
	End(ctx context.Context, userID model.ID, sessionIDs []model.ID, now, forgetBefore time.Time) error
	// ForgetPushDevices removes the push devices of every session but keep.
	ForgetPushDevices(ctx context.Context, userID, keep model.ID) error
	// KnownDevices are the devices the account signed in with, latest first.
	KnownDevices(ctx context.Context, userID model.ID) ([]model.KnownDevice, error)
	SaveKnownDevices(ctx context.Context, userID model.ID, devices []model.KnownDevice) error
}

// RefreshTokenRepository is the persistence port for refresh tokens.
type RefreshTokenRepository interface {
	Create(ctx context.Context, token *model.RefreshToken) error
	FindByHash(ctx context.Context, hash string) (*model.RefreshToken, error)
	Revoke(ctx context.Context, id model.ID) error
	RevokeAllForUser(ctx context.Context, userID model.ID) error
	// DeleteAllForUser ends every session of a user. Unlike revocation it
	// leaves no record, so a later presentation of one of those tokens is an
	// unknown token rather than reuse of a rotated one, and does not trigger
	// the family revocation that would also sign out the newly issued session.
	DeleteAllForUser(ctx context.Context, userID model.ID) error
}
