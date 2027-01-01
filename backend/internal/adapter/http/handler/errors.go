package handler

import (
	"errors"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"github.com/gin-gonic/gin"
)

// respondError is the single place that maps a domain (business) error to an
// HTTP status + machine code. Handlers stay free of status decisions: they just
// call this. An unrecognised error is treated as an internal fault — attached to
// the gin context so the request logger records it with the request id, but
// surfaced to the client only as a generic message that leaks no internals.
func respondError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, domain.ErrEmailAlreadyExists):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrIdempotencyConflict):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrCouponUsed), errors.Is(err, domain.ErrRefundExists):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrStockReservationExpired),
		errors.Is(err, domain.ErrStockReservationState):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrShopOnHoliday):
		httpx.Error(c, http.StatusConflict, httpx.CodeShopOnHoliday, err.Error())
	case errors.Is(err, domain.ErrInvalidShopHoliday):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidShopHoliday, err.Error())
	case errors.Is(err, domain.ErrVoucherWalletFull):
		httpx.Error(c, http.StatusConflict, httpx.CodeVoucherWalletFull, err.Error())
	case errors.Is(err, domain.ErrInvalidShopNews):
		httpx.Error(c, http.StatusBadRequest, "invalid_shop_news", err.Error())
	case errors.Is(err, domain.ErrShopNewsLimit):
		httpx.Error(c, http.StatusConflict, "shop_news_limit", err.Error())
	case errors.Is(err, domain.ErrInvalidQuantityDiscount):
		httpx.Error(c, http.StatusBadRequest, "invalid_quantity_discount", err.Error())
	case errors.Is(err, domain.ErrInvalidProductBulkChange):
		httpx.Error(c, http.StatusBadRequest, "invalid_product_change", err.Error())
	case errors.Is(err, domain.ErrInvalidProductDetails):
		httpx.Error(c, http.StatusBadRequest, "invalid_product_details", err.Error())
	case errors.Is(err, domain.ErrPointsUnavailable):
		httpx.Error(c, http.StatusConflict, "points_unavailable", err.Error())
	case errors.Is(err, domain.ErrInvalidBundle):
		httpx.Error(c, http.StatusBadRequest, "invalid_bundle", err.Error())
	case errors.Is(err, domain.ErrBundleLimit):
		httpx.Error(c, http.StatusConflict, "bundle_limit", err.Error())
	case errors.Is(err, domain.ErrInvalidPublishTime):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidPublishTime, err.Error())
	case errors.Is(err, domain.ErrCheckoutClosed):
		httpx.Error(c, http.StatusConflict, httpx.CodeCheckoutClosed, err.Error())
	case errors.Is(err, domain.ErrOrderNotPending):
		httpx.Error(c, http.StatusConflict, httpx.CodeOrderNotPending, err.Error())
	case errors.Is(err, domain.ErrPaymentProviderUnavailable):
		c.Header("Retry-After", "30")
		httpx.Error(c, http.StatusServiceUnavailable, httpx.CodePaymentProviderUnavailable, err.Error())
	case errors.Is(err, domain.ErrPaymentInProgress):
		httpx.Error(c, http.StatusConflict, httpx.CodePaymentInProgress, err.Error())
	case errors.Is(err, domain.ErrImageTooLarge):
		httpx.Error(c, http.StatusRequestEntityTooLarge, httpx.CodeImageTooLarge, err.Error())
	case errors.Is(err, domain.ErrInlineImage):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInlineImage, err.Error())
	case errors.Is(err, domain.ErrInvalidImage):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrTwoFactorRequired):
		httpx.Error(c, http.StatusUnauthorized, httpx.CodeTwoFactorRequired, err.Error())
	case errors.Is(err, domain.ErrTwoFactorInvalid):
		// Not 401: a signed-in client would take that for an ended session.
		httpx.Error(c, http.StatusBadRequest, httpx.CodeTwoFactorInvalid, err.Error())
	case errors.Is(err, domain.ErrTwoFactorAttempts):
		httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited, err.Error())
	case errors.Is(err, domain.ErrTwoFactorEnabled):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrInvalidCredentials),
		errors.Is(err, domain.ErrInvalidRefreshToken):
		httpx.Error(c, http.StatusUnauthorized, httpx.CodeUnauthorized, err.Error())
	case errors.Is(err, domain.ErrAccountBanned),
		errors.Is(err, domain.ErrForbidden),
		errors.Is(err, domain.ErrReviewNotVerified):
		httpx.Error(c, http.StatusForbidden, httpx.CodeForbidden, err.Error())
	case errors.Is(err, domain.ErrNotFound),
		errors.Is(err, domain.ErrProductNotOwned),
		errors.Is(err, domain.ErrCartItemNotFound),
		errors.Is(err, domain.ErrProductUnavailable),
		errors.Is(err, domain.ErrVariantNotFound),
		errors.Is(err, usecase.ErrPaymentNotFound):
		httpx.Error(c, http.StatusNotFound, httpx.CodeNotFound, err.Error())
	case errors.Is(err, domain.ErrProductInStock):
		httpx.Error(c, http.StatusConflict, httpx.CodeProductInStock, err.Error())
	case errors.Is(err, domain.ErrInvalidReviewPhoto):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidReviewPhoto, err.Error())
	case errors.Is(err, domain.ErrInvalidCancelReason):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidCancelReason, err.Error())
	case errors.Is(err, domain.ErrInvalidOrderNote):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidOrderNote, err.Error())
	case errors.Is(err, domain.ErrInvalidReviewReply):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidReviewReply, err.Error())
	case errors.Is(err, domain.ErrInvalidQuestion):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidQuestion, err.Error())
	case errors.Is(err, domain.ErrOwnProductQuestion):
		httpx.Error(c, http.StatusForbidden, httpx.CodeOwnProductQuestion, err.Error())
	case errors.Is(err, domain.ErrTooManyOpenQuestions):
		httpx.Error(c, http.StatusConflict, httpx.CodeTooManyOpenQuestions, err.Error())
	case errors.Is(err, domain.ErrInvalidPayout):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidPayout, err.Error())
	case errors.Is(err, domain.ErrInvalidPayoutAccount):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidPayoutAccount, err.Error())
	case errors.Is(err, domain.ErrPayoutExceedsBalance):
		httpx.Error(c, http.StatusConflict, httpx.CodePayoutExceedsBalance, err.Error())
	case errors.Is(err, domain.ErrPayoutAccountMissing):
		httpx.Error(c, http.StatusConflict, httpx.CodePayoutAccountMissing, err.Error())
	case errors.Is(err, domain.ErrInvalidPushToken):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidPushToken, err.Error())
	case errors.Is(err, domain.ErrInvalidFlashSale):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidFlashSale, err.Error())
	case errors.Is(err, domain.ErrFlashSaleOverlap):
		httpx.Error(c, http.StatusConflict, httpx.CodeFlashSaleOverlap, err.Error())
	case errors.Is(err, domain.ErrFlashSaleLimit):
		httpx.Error(c, http.StatusConflict, httpx.CodeFlashSaleLimit, err.Error())
	case errors.Is(err, domain.ErrFlashSaleFinished):
		httpx.Error(c, http.StatusConflict, httpx.CodeFlashSaleFinished, err.Error())
	case errors.Is(err, domain.ErrInvalidStaff):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidStaff, err.Error())
	case errors.Is(err, domain.ErrStaffExists):
		httpx.Error(c, http.StatusConflict, httpx.CodeStaffExists, err.Error())
	case errors.Is(err, domain.ErrStaffLimit):
		httpx.Error(c, http.StatusConflict, httpx.CodeStaffLimit, err.Error())
	case errors.Is(err, domain.ErrStaffNotAllowed):
		httpx.Error(c, http.StatusConflict, httpx.CodeStaffNotAllowed, err.Error())
	case errors.Is(err, domain.ErrInvalidCategories):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidCategories, err.Error())
	case errors.Is(err, domain.ErrCategoriesChanged):
		httpx.Error(c, http.StatusConflict, httpx.CodeCategoriesChanged, err.Error())
	case errors.Is(err, domain.ErrInvalidBanners):
		httpx.Error(c, http.StatusBadRequest, "invalid_banners", err.Error())
	case errors.Is(err, domain.ErrBannersChanged):
		httpx.Error(c, http.StatusConflict, "banners_changed", err.Error())
	case errors.Is(err, domain.ErrCategoryInUse):
		httpx.Error(c, http.StatusConflict, httpx.CodeCategoryInUse, err.Error())
	case errors.Is(err, domain.ErrInvalidChatMessage):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidChatMessage, err.Error())
	case errors.Is(err, domain.ErrOwnShopChat):
		httpx.Error(c, http.StatusForbidden, httpx.CodeOwnShopChat, err.Error())
	case errors.Is(err, domain.ErrInvalidReturn):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidReturn, err.Error())
	case errors.Is(err, domain.ErrReturnIneligible):
		httpx.Error(c, http.StatusConflict, httpx.CodeReturnIneligible, err.Error())
	case errors.Is(err, domain.ErrReturnExists):
		httpx.Error(c, http.StatusConflict, httpx.CodeReturnExists, err.Error())
	case errors.Is(err, domain.ErrReturnPhotosFull):
		httpx.Error(c, http.StatusConflict, httpx.CodeReturnPhotosFull, err.Error())
	case errors.Is(err, domain.ErrReturnStateChanged):
		httpx.Error(c, http.StatusConflict, httpx.CodeReturnStateChanged, err.Error())
	case errors.Is(err, domain.ErrRestockUnavailable):
		httpx.Error(c, http.StatusConflict, httpx.CodeRestockUnavailable, err.Error())
	case errors.Is(err, domain.ErrAlreadyRestocked):
		httpx.Error(c, http.StatusConflict, httpx.CodeAlreadyRestocked, err.Error())
	case errors.Is(err, domain.ErrChatBlocked):
		httpx.Error(c, http.StatusForbidden, httpx.CodeChatBlocked, err.Error())
	case errors.Is(err, domain.ErrInvalidAdminAccess):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidAdminAccess, err.Error())
	case errors.Is(err, domain.ErrOwnAdminAccess):
		httpx.Error(c, http.StatusForbidden, httpx.CodeOwnAdminAccess, err.Error())
	case errors.Is(err, domain.ErrNotAnAdmin):
		httpx.Error(c, http.StatusConflict, httpx.CodeNotAnAdmin, err.Error())
	case errors.Is(err, domain.ErrAdminAccessChanged):
		httpx.Error(c, http.StatusConflict, httpx.CodeAdminAccessChanged, err.Error())
	case errors.Is(err, domain.ErrInvalidReport):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidReport, err.Error())
	case errors.Is(err, domain.ErrOwnReviewVote):
		httpx.Error(c, http.StatusForbidden, httpx.CodeOwnReviewVote, err.Error())
	case errors.Is(err, domain.ErrOwnContent):
		httpx.Error(c, http.StatusForbidden, httpx.CodeOwnContent, err.Error())
	case errors.Is(err, domain.ErrAlreadyReported):
		httpx.Error(c, http.StatusConflict, httpx.CodeAlreadyReported, err.Error())
	case errors.Is(err, domain.ErrImportUnreadable):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeImportUnreadable, err.Error())
	case errors.Is(err, domain.ErrImportEmpty):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeImportEmpty, err.Error())
	case errors.Is(err, domain.ErrImportColumns), errors.Is(err, domain.ErrUpdateColumns),
		errors.Is(err, domain.ErrShipColumns):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeImportColumns, err.Error())
	case errors.Is(err, domain.ErrImportTooManyRows), errors.Is(err, domain.ErrUpdateTooManyRows),
		errors.Is(err, domain.ErrShipTooManyOrders):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeImportTooManyRows, err.Error())
	case errors.Is(err, domain.ErrInvalidSalesRange):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeInvalidSalesRange, err.Error())
	case errors.Is(err, domain.ErrPackingSlipUnavailable):
		httpx.Error(c, http.StatusConflict, httpx.CodePackingSlipUnavailable, err.Error())
	case errors.Is(err, domain.ErrOrderExportTooLarge):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeOrderExportTooLarge, err.Error())
	case errors.Is(err, domain.ErrReceiptUnavailable):
		httpx.Error(c, http.StatusConflict, httpx.CodeReceiptUnavailable, err.Error())
	case errors.Is(err, domain.ErrAccountHasOpenActivity):
		httpx.Error(c, http.StatusConflict, httpx.CodeAccountHasOpenActivity, err.Error())
	case errors.Is(err, domain.ErrSellerAccountDeletion):
		httpx.Error(c, http.StatusConflict, httpx.CodeSellerAccountDeletion, err.Error())
	case errors.Is(err, domain.ErrAdminAccountDeletion):
		httpx.Error(c, http.StatusForbidden, httpx.CodeForbidden, err.Error())
	case errors.Is(err, domain.ErrEmailNotVerified):
		httpx.Error(c, http.StatusForbidden, httpx.CodeEmailNotVerified, err.Error())
	case errors.Is(err, domain.ErrAccountCodeRecentlySent):
		httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited, err.Error())
	case errors.Is(err, domain.ErrPrivacyPolicyNotAccepted),
		errors.Is(err, domain.ErrInvalidConsent):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrInvalidAccountCode):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrDeliveryAddressRequired):
		httpx.Error(c, http.StatusUnprocessableEntity, httpx.CodeDeliveryAddressRequired, err.Error())
	case errors.Is(err, domain.ErrOrderCancelClosed):
		httpx.Error(c, http.StatusConflict, httpx.CodeOrderCancelClosed, err.Error())
	case errors.Is(err, domain.ErrOrderNotShipped):
		httpx.Error(c, http.StatusConflict, httpx.CodeOrderNotShipped, err.Error())
	case errors.Is(err, domain.ErrAddressChangeClosed):
		httpx.Error(c, http.StatusConflict, httpx.CodeAddressChangeClosed, err.Error())
	case errors.Is(err, domain.ErrAddressNotFound):
		httpx.Error(c, http.StatusNotFound, httpx.CodeNotFound, err.Error())
	case errors.Is(err, domain.ErrSavedItemsFull):
		httpx.Error(c, http.StatusConflict, httpx.CodeSavedItemsFull, err.Error())
	case errors.Is(err, domain.ErrAddressBookFull),
		errors.Is(err, domain.ErrAddressBookChanged):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrCartChanged):
		httpx.Error(c, http.StatusConflict, httpx.CodeConflict, err.Error())
	case errors.Is(err, domain.ErrInvalidQuickReplies):
		httpx.ValidationError(c, map[string]string{"replies": err.Error()})
	case errors.Is(err, domain.ErrInvalidShopSections):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrInvalidChatAutoReply):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrInvalidStockAlert):
		httpx.ValidationError(c, map[string]string{"threshold": err.Error()})
	case errors.Is(err, domain.ErrInvalidAddress):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrWeakPassword),
		errors.Is(err, domain.ErrCurrentPasswordIncorrect),
		errors.Is(err, domain.ErrPasswordUnchanged):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, err.Error())
	case errors.Is(err, domain.ErrCartEmpty),
		errors.Is(err, domain.ErrNoItemsSelected),
		errors.Is(err, domain.ErrInsufficientStock),
		errors.Is(err, domain.ErrInvalidProduct),
		errors.Is(err, domain.ErrInvalidSellerProfile),
		errors.Is(err, domain.ErrInvalidAdminAccount),
		errors.Is(err, domain.ErrInvalidAdminQuery),
		errors.Is(err, domain.ErrVariantRequired),
		errors.Is(err, domain.ErrCouponInvalid),
		errors.Is(err, domain.ErrRefundIneligible),
		errors.Is(err, domain.ErrInvalidRefundStatus),
		errors.Is(err, domain.ErrInvalidTicketStatus),
		errors.Is(err, usecase.ErrInvalidMoney),
		errors.Is(err, usecase.ErrPaymentMismatch),
		errors.Is(err, usecase.ErrInvalidOrderTransition):
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, err.Error())
	case errors.Is(err, usecase.ErrMockPaymentOff):
		httpx.Error(c, http.StatusForbidden, httpx.CodeForbidden, err.Error())
	default:
		_ = c.Error(err)
		httpx.Error(c, http.StatusInternalServerError, httpx.CodeInternal, "internal server error")
	}
}
