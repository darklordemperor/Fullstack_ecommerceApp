package usecase

import (
	"context"
	"net/mail"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

// AdminStats is the platform-wide summary.
type AdminStats struct {
	TotalUsers    int64   `json:"total_users"`
	TotalProducts int64   `json:"total_products"`
	TotalOrders   int64   `json:"total_orders"`
	TotalRevenue  float64 `json:"total_revenue"`
}

// AdminUsecase serves platform administration reads and moderation actions.
type AdminUsecase struct {
	users        domain.UserRepository
	products     domain.ProductRepository
	orders       domain.OrderRepository
	ops          domain.AdminOperationsRepository
	reservations domain.ReservationOperationsRepository
	questions    domain.ProductQuestionRepository
	flashSales   domain.FlashSaleRepository
	payouts      *SellerPayoutUsecase
	moderation   ContentModeration
	tx           domain.TransactionManager
	access       domain.AdminAccessRepository
	sessions     domain.RefreshTokenRepository
	outbox       domain.NotificationOutboxAdminRepository
	reconciler   ReservationReconciler
	categories   domain.ProductCategoryRepository
	banners      domain.HomeBannerRepository
	bannerImages BannerImages
}

func (u *AdminUsecase) WithReservationMonitoring(
	reservations domain.ReservationOperationsRepository,
) *AdminUsecase {
	u.reservations = reservations
	return u
}

func NewAdminUsecase(users domain.UserRepository, products domain.ProductRepository, orders domain.OrderRepository) *AdminUsecase {
	return &AdminUsecase{users: users, products: products, orders: orders}
}

func (u *AdminUsecase) WithOperations(
	ops domain.AdminOperationsRepository,
	tx domain.TransactionManager,
) *AdminUsecase {
	u.ops = ops
	u.tx = tx
	return u
}

func (u *AdminUsecase) Stats(ctx context.Context) (AdminStats, error) {
	if u.ops != nil {
		stats, err := u.ops.PlatformStats(ctx)
		if err != nil {
			return AdminStats{}, err
		}
		return AdminStats{
			TotalUsers:    stats.TotalUsers,
			TotalProducts: stats.TotalProducts,
			TotalOrders:   stats.TotalOrders,
			TotalRevenue:  float64(stats.PaidGMVSatang) / 100,
		}, nil
	}
	users, err := u.users.FindAll(ctx)
	if err != nil {
		return AdminStats{}, err
	}
	products, err := u.products.FindAllAdmin(ctx)
	if err != nil {
		return AdminStats{}, err
	}
	orders, err := u.orders.FindAll(ctx)
	if err != nil {
		return AdminStats{}, err
	}
	return AdminStats{
		TotalUsers:    int64(len(users)),
		TotalProducts: int64(len(products)),
		TotalOrders:   int64(len(orders)),
		TotalRevenue:  sumOrderTotals(orders),
	}, nil
}

func (u *AdminUsecase) Users(ctx context.Context, page model.PageRequest, filter model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return u.users.Page(ctx, page, filter)
}

func (u *AdminUsecase) Products(ctx context.Context, page model.PageRequest, search string) ([]model.Product, model.PageMeta, error) {
	return u.products.PageAdmin(ctx, page, search)
}

func (u *AdminUsecase) Orders(ctx context.Context, page model.PageRequest, search string) ([]model.Order, model.PageMeta, error) {
	return u.orders.Page(ctx, page, search)
}

func (u *AdminUsecase) ApproveSeller(ctx context.Context, id model.ID) error {
	return u.users.ApproveSeller(ctx, id)
}

func (u *AdminUsecase) SetUserBanned(ctx context.Context, id model.ID, banned bool) error {
	return u.users.SetBanned(ctx, id, banned)
}

func (u *AdminUsecase) DeleteProduct(ctx context.Context, id model.ID) error {
	deleted, err := u.products.DeleteAny(ctx, id)
	if err != nil {
		return err
	}
	if !deleted {
		return domain.ErrNotFound
	}
	return nil
}

func (u *AdminUsecase) OperationsSummary(
	ctx context.Context,
) (*model.AdminOperationsSummary, error) {
	return u.ops.Summary(ctx)
}

func (u *AdminUsecase) ReservationIssues(
	ctx context.Context,
	page, limit int,
) (*model.AdminStockReservationPage, error) {
	now := time.Now().UTC()
	return u.reservations.FindAdminIssues(
		ctx,
		now,
		now.Add(-5*time.Minute),
		page,
		limit,
	)
}

func (u *AdminUsecase) OrderPage(
	ctx context.Context,
	query model.AdminOrderQuery,
) (*model.AdminOrderPage, error) {
	if !validOrderStatus(query.Status) ||
		!validPaymentStatus(query.PaymentStatus) {
		return nil, domain.ErrInvalidAdminQuery
	}
	return u.ops.OrderPage(ctx, query)
}

func (u *AdminUsecase) CouponRedemptions(
	ctx context.Context,
	couponID model.ID,
	status string,
	page, limit int,
) (*model.AdminCouponRedemptionPage, error) {
	status = strings.ToLower(strings.TrimSpace(status))
	switch status {
	case "", model.CouponUsageReserved, model.CouponUsageRedeemed,
		model.CouponUsageReleased:
	default:
		return nil, domain.ErrCouponInvalid
	}
	coupon, err := u.ops.FindCoupon(ctx, couponID)
	if err != nil {
		return nil, err
	}
	if coupon == nil {
		return nil, domain.ErrNotFound
	}
	items, meta, err := u.ops.CouponRedemptions(
		ctx, couponID, status, page, limit,
	)
	if err != nil {
		return nil, err
	}
	return &model.AdminCouponRedemptionPage{
		Coupon: *coupon,
		Items:  items,
		Meta:   meta,
	}, nil
}

func (u *AdminUsecase) AuditPage(
	ctx context.Context,
	query model.AdminAuditQuery,
) (*model.AdminAuditPage, error) {
	query.Reference = strings.TrimSpace(query.Reference)
	if query.Reference != "" && !validAdminReference.MatchString(query.Reference) {
		return nil, domain.ErrInvalidAdminQuery
	}
	return u.ops.AuditPage(ctx, query)
}

func (u *AdminUsecase) CreateAdminAccount(
	ctx context.Context,
	actor model.AdminActor,
	req model.CreateAdminAccountRequest,
) (*model.User, error) {
	req.Name = strings.TrimSpace(req.Name)
	req.Lastname = strings.TrimSpace(req.Lastname)
	req.Email = strings.ToLower(strings.TrimSpace(req.Email))
	if !validAdminAccount(req) {
		return nil, domain.ErrInvalidAdminAccount
	}
	existing, err := u.users.FindByEmail(ctx, req.Email)
	if err != nil {
		return nil, err
	}
	if existing != nil {
		return nil, domain.ErrEmailAlreadyExists
	}
	actorUser, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return nil, err
	}
	if actorUser == nil || !hasRole(actorUser.Role, "admin_manager") {
		return nil, domain.ErrForbidden
	}
	hash, err := bcrypt.GenerateFromPassword(
		[]byte(req.Password),
		bcrypt.DefaultCost,
	)
	if err != nil {
		return nil, err
	}
	user := &model.User{
		Name: req.Name, Lastname: req.Lastname, Email: req.Email,
		Password: string(hash), Role: []string{"admin"},
		SellerStatus: "none",
	}
	write := func(writeCtx context.Context) error {
		if err := u.users.Create(writeCtx, user); err != nil {
			return err
		}
		return u.ops.RecordAudit(writeCtx, &model.AdminAuditLog{
			ActorID: actor.ID, ActorEmail: actorUser.Email,
			RequestID: actor.RequestID, TraceID: actor.TraceID,
			Action: "admin_account.created", TargetType: "user",
			TargetID: user.ID,
			Metadata: map[string]string{"email": user.Email, "role": "admin"},
		})
	}
	if u.tx != nil {
		if err := u.tx.WithinTransaction(ctx, write); err != nil {
			return nil, err
		}
	} else if err := write(ctx); err != nil {
		return nil, err
	}
	return user, nil
}

func (u *AdminUsecase) ApproveSellerAs(
	ctx context.Context,
	actor model.AdminActor,
	targetID model.ID,
) error {
	target, err := u.users.FindByID(ctx, targetID)
	if err != nil {
		return err
	}
	if target == nil {
		return domain.ErrNotFound
	}
	return u.auditMutation(
		ctx, actor, "seller.approved", "user", targetID,
		map[string]string{"email": target.Email},
		func(writeCtx context.Context) error {
			return u.users.ApproveSeller(writeCtx, targetID)
		},
	)
}

func (u *AdminUsecase) SetUserBannedAs(
	ctx context.Context,
	actor model.AdminActor,
	targetID model.ID,
	banned bool,
) error {
	if actor.ID == targetID && banned {
		return domain.ErrForbidden
	}
	target, err := u.users.FindByID(ctx, targetID)
	if err != nil {
		return err
	}
	if target == nil {
		return domain.ErrNotFound
	}
	if banned && hasRole(target.Role, "admin") {
		return domain.ErrForbidden
	}
	return u.auditMutation(
		ctx, actor, "user.ban_changed", "user", targetID,
		map[string]string{
			"email":  target.Email,
			"banned": boolString(banned),
		},
		func(writeCtx context.Context) error {
			return u.users.SetBanned(writeCtx, targetID, banned)
		},
	)
}

func (u *AdminUsecase) DeleteProductAs(
	ctx context.Context,
	actor model.AdminActor,
	productID model.ID,
) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	return u.auditMutation(
		ctx, actor, "product.deleted", "product", productID,
		map[string]string{"name": product.Name},
		func(writeCtx context.Context) error {
			return u.DeleteProduct(writeCtx, productID)
		},
	)
}

// WithQuestions lets admins remove product questions.
func (u *AdminUsecase) WithQuestions(questions domain.ProductQuestionRepository) *AdminUsecase {
	u.questions = questions
	return u
}

// DeleteQuestionAs removes a product question (moderation), records it in
// the admin audit log with the question text, closes its reports as
// actioned and tells the asker why. An empty reason is "other".
func (u *AdminUsecase) DeleteQuestionAs(
	ctx context.Context,
	actor model.AdminActor,
	questionID model.ID,
	reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	question, err := u.questions.FindByID(ctx, questionID)
	if err != nil {
		return err
	}
	if question == nil {
		return domain.ErrNotFound
	}
	return u.auditMutation(
		ctx, actor, "product_question.deleted", "product_question", questionID,
		map[string]string{"product_id": question.ProductID.Hex(), "question": question.Question, "reason": reason},
		func(writeCtx context.Context) error {
			deleted, err := u.questions.Delete(writeCtx, questionID)
			if err != nil {
				return err
			}
			if !deleted {
				return domain.ErrNotFound
			}
			return u.closeAndNotify(writeCtx, actor, model.ReportTargetQuestion, questionID,
				question.CustomerID, question.ProductID, model.RemovedQuestion, reason)
		},
	)
}

// WithFlashSales lets admins cancel any seller's flash sale.
func (u *AdminUsecase) WithFlashSales(sales domain.FlashSaleRepository) *AdminUsecase {
	u.flashSales = sales
	return u
}

// CancelFlashSaleAs stops a sale that has not ended and records it in the
// admin audit log.
func (u *AdminUsecase) CancelFlashSaleAs(
	ctx context.Context,
	actor model.AdminActor,
	saleID model.ID,
) error {
	sale, err := u.flashSales.FindByID(ctx, saleID)
	if err != nil {
		return err
	}
	if sale == nil {
		return domain.ErrNotFound
	}
	return u.auditMutation(
		ctx, actor, "flash_sale.cancelled", "flash_sale", saleID,
		map[string]string{"product_id": sale.ProductID.Hex(), "product_name": sale.ProductName},
		func(writeCtx context.Context) error {
			cancelled, err := u.flashSales.Cancel(writeCtx, saleID, "", time.Now().UTC())
			if err != nil {
				return err
			}
			if !cancelled {
				return domain.ErrFlashSaleFinished
			}
			return nil
		},
	)
}

// WithPayouts lets admins record payouts and read payout accounts.
func (u *AdminUsecase) WithPayouts(payouts *SellerPayoutUsecase) *AdminUsecase {
	u.payouts = payouts
	return u
}

// RecordPayoutAs records money the admin transferred to a seller
// off-platform, in the same transaction as its audit entry.
func (u *AdminUsecase) RecordPayoutAs(
	ctx context.Context,
	actor model.AdminActor,
	req model.PayoutRequest,
) (*model.SellerPayout, error) {
	sellerID, err := model.IDFromHex(strings.TrimSpace(req.SellerID))
	if err != nil || !req.Valid() {
		return nil, domain.ErrInvalidPayout
	}
	actorUser, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return nil, err
	}
	if actorUser == nil {
		return nil, domain.ErrForbidden
	}
	var payout *model.SellerPayout
	err = u.auditMutation(
		ctx, actor, "payout.recorded", "seller", sellerID,
		map[string]string{"amount_satang": strconv.FormatInt(req.AmountSatang, 10), "reference": strings.TrimSpace(req.Reference)},
		func(writeCtx context.Context) error {
			recorded, err := u.payouts.recordPayout(writeCtx, actor.ID, actorUser.Email, sellerID, req)
			payout = recorded
			return err
		},
	)
	return payout, err
}

// PayoutAccountAs reads a seller's full payout account and records the
// read in the audit log.
func (u *AdminUsecase) PayoutAccountAs(
	ctx context.Context,
	actor model.AdminActor,
	sellerID model.ID,
) (*model.PayoutAccount, error) {
	var account *model.PayoutAccount
	err := u.auditMutation(ctx, actor, "payout_account.viewed", "seller", sellerID, nil,
		func(writeCtx context.Context) error {
			found, err := u.payouts.adminAccount(writeCtx, sellerID)
			account = found
			return err
		},
	)
	return account, err
}

func (u *AdminUsecase) auditMutation(
	ctx context.Context,
	actor model.AdminActor,
	action, targetType string,
	targetID model.ID,
	metadata map[string]string,
	mutate func(context.Context) error,
) error {
	if u.ops == nil {
		return mutate(ctx)
	}
	actorUser, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return err
	}
	if actorUser == nil {
		return domain.ErrForbidden
	}
	write := func(writeCtx context.Context) error {
		if err := mutate(writeCtx); err != nil {
			return err
		}
		return u.ops.RecordAudit(writeCtx, &model.AdminAuditLog{
			ActorID: actor.ID, ActorEmail: actorUser.Email,
			RequestID: actor.RequestID, TraceID: actor.TraceID,
			Action: action, TargetType: targetType, TargetID: targetID,
			Metadata: metadata,
		})
	}
	if u.tx != nil {
		return u.tx.WithinTransaction(ctx, write)
	}
	return write(ctx)
}

func validAdminAccount(req model.CreateAdminAccountRequest) bool {
	if req.Name == "" || len(req.Name) > 100 ||
		req.Lastname == "" || len(req.Lastname) > 100 ||
		len(req.Email) > 254 ||
		len(req.Password) < 12 || len(req.Password) > 72 {
		return false
	}
	address, err := mail.ParseAddress(req.Email)
	if err != nil || !strings.EqualFold(address.Address, req.Email) {
		return false
	}
	var lower, upper, digit bool
	for _, value := range req.Password {
		lower = lower || unicode.IsLower(value)
		upper = upper || unicode.IsUpper(value)
		digit = digit || unicode.IsDigit(value)
	}
	return lower && upper && digit
}

func validOrderStatus(status string) bool {
	switch status {
	case "", model.OrderStatusPendingPayment, model.OrderStatusPaid,
		model.OrderStatusProcessing, model.OrderStatusShipped,
		model.OrderStatusDelivered, model.OrderStatusCancelled,
		model.OrderStatusRefunded:
		return true
	default:
		return false
	}
}

func validPaymentStatus(status string) bool {
	switch status {
	case "", model.PaymentStatusPending, model.PaymentStatusPaid,
		model.PaymentStatusFailed, model.PaymentStatusRefunded:
		return true
	default:
		return false
	}
}

func boolString(value bool) string {
	if value {
		return "true"
	}
	return "false"
}

func hasRole(roles []string, target string) bool {
	for _, role := range roles {
		if role == target {
			return true
		}
	}
	return false
}

var validAdminReference = regexp.MustCompile(
	`^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$`,
)
