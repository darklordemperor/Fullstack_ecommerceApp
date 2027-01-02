import 'package:flutter/foundation.dart';

/// Stable widget selectors shared by integration tests and production widgets.
abstract final class AppWidgetKeys {
  static const loginEmailField = ValueKey<String>('login-email-field');
  static const loginTwoFactorField = ValueKey<String>('login-two-factor-field');
  static const loginPasswordField = ValueKey<String>('login-password-field');
  static const loginSubmitButton = ValueKey<String>('login-submit-button');
  static const loginSignedOutMessage = ValueKey<String>('login-signed-out-message');
  static const homeScreen = ValueKey<String>('home-screen');
  static const searchCorrectionNote = ValueKey<String>('search-correction-note');
  static const loadMoreButton = ValueKey<String>('load-more-button');
  // Destinations of the main shell's bottom bar (a rail on wide windows).
  static const navHomeTab = ValueKey<String>('nav-home-tab');
  static const navWishlistTab = ValueKey<String>('nav-wishlist-tab');
  static const navCartTab = ValueKey<String>('nav-cart-tab');
  static const navNotificationsTab = ValueKey<String>('nav-notifications-tab');
  static const navAccountTab = ValueKey<String>('nav-account-tab');
  static const navSelectedIndicator = ValueKey<String>('nav-selected-indicator');
  static const savedFollowingTab = ValueKey<String>('saved-following-tab');
  static const accountOrdersButton = ValueKey<String>('account-orders-button');
  static const accountSellerDashboardButton = ValueKey<String>('account-seller-dashboard-button');
  static const accountChatsButton = ValueKey<String>('account-chats-button');
  static const accountShopWorkButton = ValueKey<String>('account-shop-work');
  static const accountShopChatsButton = ValueKey<String>('account-shop-chats-button');
  static const accountVouchersButton = ValueKey<String>('account-vouchers-button');
  static const checkoutUseVoucher = ValueKey<String>('checkout-use-voucher');
  static ValueKey<String> saveVoucher(String id) => ValueKey<String>('save-voucher-$id');
  static ValueKey<String> walletVoucher(String code) => ValueKey<String>('wallet-voucher-$code');
  static const accountReturnsButton = ValueKey<String>('account-returns-button');
  static const accountShopReturnsButton = ValueKey<String>('account-shop-returns-button');
  static const orderReturnButton = ValueKey<String>('order-return-button');
  static const returnReasonField = ValueKey<String>('return-reason-field');
  static const returnNoteField = ValueKey<String>('return-note-field');
  static const returnSubmit = ValueKey<String>('return-submit');
  static const returnCarrierField = ValueKey<String>('return-carrier-field');
  static const returnTrackingField = ValueKey<String>('return-tracking-field');
  static const returnSellerNoteField = ValueKey<String>('return-seller-note-field');
  static const returnDialogSubmit = ValueKey<String>('return-dialog-submit');
  static ValueKey<String> returnCard(String returnId) => ValueKey<String>('return-card-$returnId');
  static ValueKey<String> returnLine(int index) => ValueKey<String>('return-line-$index');
  static ValueKey<String> returnLineFewer(int index) =>
      ValueKey<String>('return-line-fewer-$index');
  static ValueKey<String> returnLineMore(int index) => ValueKey<String>('return-line-more-$index');
  static ValueKey<String> returnAction(String returnId, String action) =>
      ValueKey<String>('return-$action-$returnId');
  static const profileLogoutButton = ValueKey<String>('profile-logout-button');
  static const profileEditButton = ValueKey<String>('profile-edit-button');
  static const profilePhotoButton = ValueKey<String>('profile-photo-button');
  static const profileChangePasswordButton = ValueKey<String>('profile-change-password-button');
  static const changePasswordCurrentField = ValueKey<String>('change-password-current-field');
  static const changePasswordNewField = ValueKey<String>('change-password-new-field');
  static const changePasswordConfirmField = ValueKey<String>('change-password-confirm-field');
  static const changePasswordSubmitButton = ValueKey<String>('change-password-submit-button');
  static const profileAddressesButton = ValueKey<String>('profile-addresses-button');
  static const addressAddButton = ValueKey<String>('address-add-button');
  static const addressSaveButton = ValueKey<String>('address-save-button');
  static const addressRecipientField = ValueKey<String>('address-recipient-field');
  static const addressPhoneField = ValueKey<String>('address-phone-field');
  static const addressLine1Field = ValueKey<String>('address-line1-field');
  static const addressLine2Field = ValueKey<String>('address-line2-field');
  static const addressSubdistrictField = ValueKey<String>('address-subdistrict-field');
  static const addressDistrictField = ValueKey<String>('address-district-field');
  static const addressProvinceField = ValueKey<String>('address-province-field');
  static const addressPostalCodeField = ValueKey<String>('address-postal-code-field');
  static const addressDefaultSwitch = ValueKey<String>('address-default-switch');
  static const checkoutAddressCard = ValueKey<String>('checkout-address-card');
  static const checkoutManageAddressesButton = ValueKey<String>('checkout-manage-addresses-button');
  static const loginForgotPasswordButton = ValueKey<String>('login-forgot-password-button');
  static const forgotEmailField = ValueKey<String>('forgot-email-field');
  static const forgotSendCodeButton = ValueKey<String>('forgot-send-code-button');
  static const forgotCodeField = ValueKey<String>('forgot-code-field');
  static const forgotNewPasswordField = ValueKey<String>('forgot-new-password-field');
  static const forgotConfirmPasswordField = ValueKey<String>('forgot-confirm-password-field');
  static const forgotResetButton = ValueKey<String>('forgot-reset-button');
  static const verifyEmailSendButton = ValueKey<String>('verify-email-send-button');
  static const verifyEmailCodeField = ValueKey<String>('verify-email-code-field');
  static const verifyEmailSubmitButton = ValueKey<String>('verify-email-submit-button');
  static const profileChangeEmailButton = ValueKey<String>('profile-change-email-button');
  static const changeEmailNewField = ValueKey<String>('change-email-new-field');
  static const changeEmailPasswordField = ValueKey<String>('change-email-password-field');
  static const changeEmailSendButton = ValueKey<String>('change-email-send-button');
  static const changeEmailCodeField = ValueKey<String>('change-email-code-field');
  static const changeEmailConfirmButton = ValueKey<String>('change-email-confirm-button');
  static const profileVerifyEmailButton = ValueKey<String>('profile-verify-email-button');
  static const sellerApplyVerifyEmailButton = ValueKey<String>('seller-apply-verify-email-button');
  static const profileDeleteAccountButton = ValueKey<String>('profile-delete-account-button');
  static const deleteAccountPasswordField = ValueKey<String>('delete-account-password-field');
  static const deleteAccountConfirmCheckbox = ValueKey<String>('delete-account-confirm-checkbox');
  static const deleteAccountSubmitButton = ValueKey<String>('delete-account-submit-button');
  static const registerPrivacyCheckbox = ValueKey<String>('register-privacy-checkbox');
  static const registerMarketingCheckbox = ValueKey<String>('register-marketing-checkbox');
  static const registerPrivacyPolicyLink = ValueKey<String>('register-privacy-policy-link');
  static const profilePrivacyButton = ValueKey<String>('profile-privacy-button');
  static const profilePrivacyBanner = ValueKey<String>('profile-privacy-banner');
  static const privacyAcceptPolicyButton = ValueKey<String>('privacy-accept-policy-button');
  static const privacyReadPolicyButton = ValueKey<String>('privacy-read-policy-button');
  static const privacyMarketingSwitch = ValueKey<String>('privacy-marketing-switch');
  static const privacyExportButton = ValueKey<String>('privacy-export-button');
  static const orderPayAgainButton = ValueKey<String>('order-pay-again-button');
  static const catalogSearchField = ValueKey<String>('catalog-search-field');
  static const shopHolidayStart = ValueKey<String>('shop-holiday-start');
  static const shopHolidayMessage = ValueKey<String>('shop-holiday-message');
  static const shopHolidayConfirm = ValueKey<String>('shop-holiday-confirm');
  static const shopHolidayEnd = ValueKey<String>('shop-holiday-end');
  static const orderBuyAgainButton = ValueKey<String>('order-buy-again-button');
  static const orderReceiptButton = ValueKey<String>('order-receipt-button');
  static const reviewTitleField = ValueKey<String>('review-title-field');
  static const reviewBodyField = ValueKey<String>('review-body-field');
  static const reviewSubmitButton = ValueKey<String>('review-submit');
  static const reviewAddPhotoButton = ValueKey<String>('review-add-photo');
  static const reviewPhotoViewer = ValueKey<String>('review-photo-viewer');
  static const reviewPhotoViewerClose = ValueKey<String>('review-photo-viewer-close');
  static ValueKey<String> reviewDraftPhoto(int index) =>
      ValueKey<String>('review-draft-photo-$index');
  static ValueKey<String> reviewRemovePhoto(int index) =>
      ValueKey<String>('review-remove-photo-$index');
  static ValueKey<String> reviewPhotoThumbnail(int index) =>
      ValueKey<String>('review-photo-$index');
  static const payoutAvailable = ValueKey<String>('payout-available');
  static const payoutOwed = ValueKey<String>('payout-owed');
  static const payoutAccountEditButton = ValueKey<String>('payout-account-edit');
  static const payoutBankField = ValueKey<String>('payout-bank-field');
  static const payoutAccountNameField = ValueKey<String>('payout-account-name-field');
  static const payoutAccountNumberField = ValueKey<String>('payout-account-number-field');
  static const payoutAccountSaveButton = ValueKey<String>('payout-account-save');
  static ValueKey<String> payoutLedgerEntry(String id) => ValueKey<String>('payout-ledger-$id');
  static const notificationsPushSettingsButton = ValueKey<String>(
    'notifications-push-settings-button',
  );
  static const pushPreferencesCard = ValueKey<String>('push-preferences-card');
  static const pushPrefOrdersSwitch = ValueKey<String>('push-pref-orders-switch');
  static const pushPrefStockAlertsSwitch = ValueKey<String>('push-pref-stock-alerts-switch');
  static const pushPrefQuestionsSwitch = ValueKey<String>('push-pref-questions-switch');
  static const pushPrefShopsSwitch = ValueKey<String>('push-pref-shops-switch');
  static const orderEmailsSwitch = ValueKey<String>('order-emails-switch');
  static const reviewRemindersSwitch = ValueKey<String>('review-reminders-switch');
  static const expiryRemindersSwitch = ValueKey<String>('expiry-reminders-switch');
  static const cartRemindersSwitch = ValueKey<String>('cart-reminders-switch');
  static const pushPrefWishlistDealsSwitch = ValueKey<String>('push-pref-wishlist-deals-switch');
  static const flashSaleBanner = ValueKey<String>('flash-sale-banner');
  static const flashSaleRail = ValueKey<String>('flash-sale-rail');
  static const sellerNewFlashSaleButton = ValueKey<String>('seller-new-flash-sale');
  static const flashSaleSaveButton = ValueKey<String>('flash-sale-save');
  static ValueKey<String> sellerCancelFlashSale(String id) =>
      ValueKey<String>('seller-cancel-flash-sale-$id');
  static ValueKey<String> adminTicketCard(String id) => ValueKey<String>('admin-ticket-$id');
  static ValueKey<String> adminRefundCard(String id) => ValueKey<String>('admin-refund-$id');
  static ValueKey<String> adminQuestionCard(String id) => ValueKey<String>('admin-question-$id');
  static ValueKey<String> adminReturnCard(String id) => ValueKey<String>('admin-return-$id');
  static ValueKey<String> sellerReturnProduct(String productId) =>
      ValueKey<String>('seller-return-product-$productId');
  static ValueKey<String> adminFlashSaleCard(String id) => ValueKey<String>('admin-flash-sale-$id');
  static ValueKey<String> adminTicketReply(String id) => ValueKey<String>('admin-ticket-reply-$id');
  static ValueKey<String> adminTicketSend(String id) => ValueKey<String>('admin-ticket-send-$id');
  static ValueKey<String> adminTicketStatus(String id) =>
      ValueKey<String>('admin-ticket-status-$id');
  static ValueKey<String> adminTicketPriority(String id) =>
      ValueKey<String>('admin-ticket-priority-$id');
  static ValueKey<String> adminTicketSave(String id) => ValueKey<String>('admin-ticket-save-$id');
  static ValueKey<String> adminRefundNote(String id) => ValueKey<String>('admin-refund-note-$id');
  static ValueKey<String> adminRefundApprove(String id) =>
      ValueKey<String>('admin-refund-approve-$id');
  static ValueKey<String> adminRefundReject(String id) =>
      ValueKey<String>('admin-refund-reject-$id');
  static ValueKey<String> adminRefundRecheck(String id) =>
      ValueKey<String>('admin-refund-recheck-$id');
  static const ratingFilter = ValueKey<String>('catalog-rating-filter');
  static ValueKey<String> reviewHelpful(String id) => ValueKey<String>('review-helpful-$id');
  static ValueKey<String> reviewOrder(String order) => ValueKey<String>('review-order-$order');
  static ValueKey<String> reviewStars(int stars) => ValueKey<String>('review-stars-$stars');
  static const reviewPhotosOnly = ValueKey<String>('review-photos-only');
  static ValueKey<String> reviewReport(String id) => ValueKey<String>('review-report-$id');
  static ValueKey<String> questionReport(String id) => ValueKey<String>('question-report-$id');
  static ValueKey<String> reportReason(String reason) => ValueKey<String>('report-reason-$reason');
  static const reportNote = ValueKey<String>('report-note');
  static const reportSubmit = ValueKey<String>('report-submit');
  static ValueKey<String> adminReport(String id) => ValueKey<String>('admin-report-$id');
  static ValueKey<String> adminDismissReport(String id) =>
      ValueKey<String>('admin-dismiss-report-$id');
  static ValueKey<String> adminRemoveReported(String id) =>
      ValueKey<String>('admin-remove-reported-$id');
  static ValueKey<String> adminRemoveReviewPhoto(String id, int index) =>
      ValueKey<String>('admin-remove-review-photo-$id-$index');
  static const adminRemovalConfirm = ValueKey<String>('admin-removal-confirm');
  static ValueKey<String> adminRemoveQuestion(String id) =>
      ValueKey<String>('admin-remove-question-$id');
  static ValueKey<String> adminFilter(String group, int index) => ValueKey<String>('$group-$index');
  static const orderCancelButton = ValueKey<String>('order-cancel-button');
  static const orderCancelConfirmButton = ValueKey<String>('order-cancel-confirm-button');
  static const productAddToCartButton = ValueKey<String>('product-add-to-cart-button');
  static const productCartButton = ValueKey<String>('product-cart-button');
  static const productOutOfStock = ValueKey<String>('product-out-of-stock');
  static const productRestockNotifyButton = ValueKey<String>('product-restock-notify-button');
  static const productRestockCancelButton = ValueKey<String>('product-restock-cancel-button');
  static const productQuestionsSection = ValueKey<String>('product-questions-section');
  static const productAskQuestionButton = ValueKey<String>('product-ask-question-button');
  static const supportSendPhotoButton = ValueKey<String>('support-send-photo-button');
  static const productCompareToggle = ValueKey<String>('product-compare-toggle');
  static const productCompareOpen = ValueKey<String>('product-compare-open');
  static ValueKey<String> comparedProduct(String id) => ValueKey('compared-product-$id');
  static const orderReceivedButton = ValueKey<String>('order-received-button');
  static const orderReceivedConfirm = ValueKey<String>('order-received-confirm');
  static const orderChangeAddressButton = ValueKey<String>('order-change-address-button');
  static const productChatWithShopButton = ValueKey<String>('product-chat-with-shop-button');
  static const chatComposerField = ValueKey<String>('chat-composer-field');
  static const chatSendButton = ValueKey<String>('chat-send-button');
  static const offlineBanner = ValueKey('offline-banner');
  static const offlineCheckButton = ValueKey('offline-check');
  static const chatPhotoButton = ValueKey('chat-photo');
  static const chatPhotoThumbnail = ValueKey('chat-photo-thumbnail');
  static const chatPhotoSendButton = ValueKey('chat-photo-send');
  static const chatMenuButton = ValueKey<String>('chat-menu-button');
  static const chatBlockMenuItem = ValueKey<String>('chat-block-menu-item');
  static const chatUnblockMenuItem = ValueKey<String>('chat-unblock-menu-item');
  static const chatBlockConfirmButton = ValueKey<String>('chat-block-confirm-button');
  static const chatBlockedBanner = ValueKey<String>('chat-blocked-banner');
  static const chatUnblockButton = ValueKey<String>('chat-unblock-button');
  static ValueKey<String> chatBubble(String messageId) =>
      ValueKey<String>('chat-bubble-$messageId');
  static ValueKey<String> conversationTile(String conversationId) =>
      ValueKey<String>('conversation-tile-$conversationId');
  static const productTextEntryField = ValueKey<String>('product-text-entry-field');
  static const productTextEntrySubmit = ValueKey<String>('product-text-entry-submit');
  static ValueKey<String> sellerReplyToReview(String id) =>
      ValueKey<String>('seller-reply-to-review-$id');
  static ValueKey<String> adminRemoveReviewReply(String id) =>
      ValueKey<String>('admin-remove-review-reply-$id');
  static const sellerAnswerQuestionButton = ValueKey<String>('seller-answer-question-button');
  static const cartCheckoutButton = ValueKey<String>('cart-checkout-button');
  static const orderTimeline = ValueKey<String>('order-timeline');
  static const orderCopyTrackingButton = ValueKey<String>('order-copy-tracking-button');
  static const checkoutShippingRow = ValueKey<String>('checkout-shipping-row');
  static const orderShippingRow = ValueKey<String>('order-shipping-row');
  static const sellerShippingFeeField = ValueKey<String>('seller-shipping-fee-field');
  static const sellerPackingDaysField = ValueKey<String>('seller-packing-days-field');
  static const sellerDeliveryMinField = ValueKey<String>('seller-delivery-min-field');
  static const sellerDeliveryMaxField = ValueKey<String>('seller-delivery-max-field');
  static const sellerFreeShippingField = ValueKey<String>('seller-free-shipping-field');
  static const checkoutPlaceOrderButton = ValueKey<String>('checkout-place-order-button');

  static ValueKey<String> productCard(String productId) =>
      ValueKey<String>('product-card-$productId');

  static ValueKey<String> cartLine(String lineId) => ValueKey<String>('cart-line-$lineId');

  static const profileDevicesButton = ValueKey<String>('profile-devices');
  static const devicesSignOutOthers = ValueKey<String>('devices-sign-out-others');
  static const deviceSignOutConfirm = ValueKey<String>('device-sign-out-confirm');
  static ValueKey<String> deviceSignOut(String id) => ValueKey<String>('device-sign-out-$id');
  static ValueKey<String> checkoutNote(String sellerId) =>
      ValueKey<String>('checkout-note-$sellerId');
  static const orderSearch = ValueKey<String>('order-search');
  static ValueKey<String> orderGroup(String group) => ValueKey<String>('order-group-$group');
  static const shopNewsOpen = ValueKey<String>('shop-news-open');
  static const shopNewsText = ValueKey<String>('shop-news-text');
  static const shopNewsSend = ValueKey<String>('shop-news-send');
  static const shopNewsSwitch = ValueKey<String>('shop-news-switch');
  static const stockForecastOpen = ValueKey<String>('stock-forecast-open');
  static const shipOrdersOpen = ValueKey<String>('ship-orders-open');
  static const shipOrdersCheck = ValueKey<String>('ship-orders-check');
  static const shipOrdersConfirm = ValueKey<String>('ship-orders-confirm');
  static ValueKey<String> shipOrderNumber(String id) => ValueKey('ship-order-number-$id');
  static const downloadOrders = ValueKey<String>('download-orders');
  static ValueKey<String> shopCancelOrder(String orderId) => ValueKey('shop-cancel-$orderId');
  static ValueKey<String> shopCancelLine(int index) => ValueKey('shop-cancel-line-$index');
  static ValueKey<String> orderCancelReason(String reason) =>
      ValueKey<String>('order-cancel-reason-$reason');
  static ValueKey<String> copyProductButton(String productId) =>
      ValueKey('copy-product-$productId');
  static ValueKey<String> shopDayOff(int weekday) => ValueKey('shop-day-off-$weekday');
  static const shopDayOffAdd = ValueKey<String>('shop-day-off-add');
  static const chatAutoReplyOpen = ValueKey<String>('chat-auto-reply-open');
  static const chatAutoReplySwitch = ValueKey<String>('chat-auto-reply-switch');
  static const chatAutoReplyText = ValueKey<String>('chat-auto-reply-text');
  static const chatAutoReplyOpens = ValueKey<String>('chat-auto-reply-opens');
  static const chatAutoReplyCloses = ValueKey<String>('chat-auto-reply-closes');
  static const chatAutoReplySave = ValueKey<String>('chat-auto-reply-save');
  static const specificationAdd = ValueKey<String>('specification-add');
  static const sizeTableText = ValueKey<String>('size-table-text');
  static ValueKey<String> specificationName(int index) => .new('specification-name-$index');
  static ValueKey<String> specificationValue(int index) => .new('specification-value-$index');
  static const accountPointsButton = ValueKey<String>('account-points');
  static const checkoutPoints = ValueKey<String>('checkout-points');
  static const checkoutPointsRow = ValueKey<String>('checkout-points-row');
  static const bundlesOpen = ValueKey<String>('bundles-open');
  static const bundleCreate = ValueKey<String>('bundle-create');
  static const bundleName = ValueKey<String>('bundle-name');
  static const bundlePercent = ValueKey<String>('bundle-percent');
  static const bundleProducts = ValueKey<String>('bundle-products');
  static const bundleSave = ValueKey<String>('bundle-save');
  static const checkoutBundleRow = ValueKey<String>('checkout-bundle-row');
  static Key bundleOffer(String id) => ValueKey<String>('bundle-offer-$id');
  static Key bundleAddAll(String id) => ValueKey<String>('bundle-add-all-$id');
  static const wishlistShare = ValueKey<String>('wishlist-share');
  static const wishlistShareSend = ValueKey<String>('wishlist-share-send');
  static const wishlistShareStop = ValueKey<String>('wishlist-share-stop');
  static const homeBanners = ValueKey<String>('home-banners');
  static const changeProductsOpen = ValueKey<String>('change-products-open');
  static const changeProductsAll = ValueKey<String>('change-products-all');
  static const changeProductsHide = ValueKey<String>('change-products-hide');
  static const changeProductsShow = ValueKey<String>('change-products-show');
  static const changeProductsCategory = ValueKey<String>('change-products-category');
  static ValueKey<String> changeProduct(String id) => ValueKey('change-product-$id');
  static const shopSectionsOpen = ValueKey<String>('shop-sections-open');
  static const shopFeaturedCard = ValueKey<String>('shop-featured-card');
  static const shopSectionAdd = ValueKey<String>('shop-section-add');
  static const shopSectionName = ValueKey<String>('shop-section-name');
  static const shopSectionNameSave = ValueKey<String>('shop-section-name-save');
  static const shopSectionProductsSave = ValueKey<String>('shop-section-products-save');
  static ValueKey<String> shopSectionCard(String name) => .new('shop-section-$name');
  static ValueKey<String> shopSectionProduct(String id) => .new('shop-section-product-$id');
  static const reviewsShowMore = ValueKey<String>('reviews-show-more');
  static ValueKey<String> packingSlip(String orderId) => ValueKey<String>('packing-slip-$orderId');
  static const chatQuickReplies = ValueKey<String>('chat-quick-replies');
  static const quickReplyAdd = ValueKey<String>('quick-reply-add');
  static const stockAlertField = ValueKey<String>('stock-alert-field');
  static const stockAlertSave = ValueKey<String>('stock-alert-save');

  static ValueKey<String> quantityDiscountButton(String productId) =>
      ValueKey('quantity-discount-$productId');
  static const quantityDiscountUnits = ValueKey<String>('quantity-discount-units');
  static const quantityDiscountPercent = ValueKey<String>('quantity-discount-percent');
  static const quantityDiscountSave = ValueKey<String>('quantity-discount-save');
  static ValueKey<String> stockAlertButton(String productId) =>
      ValueKey<String>('stock-alert-$productId');
  static const productStartLater = ValueKey<String>('product-start-later');
  static Key scheduleProductButton(String productId) => ValueKey('schedule-product-$productId');
  static Key hideProductButton(String productId) => ValueKey('hide-product-$productId');

  static ValueKey<String> saveForLater(String lineId) =>
      ValueKey<String>('cart-save-for-later-$lineId');

  static ValueKey<String> savedCartLine(String lineId) =>
      ValueKey<String>('saved-cart-line-$lineId');

  static ValueKey<String> moveToCart(String lineId) => ValueKey<String>('move-to-cart-$lineId');

  static ValueKey<String> storefrontProduct(String section, String productId) =>
      ValueKey<String>('storefront-$section-$productId');

  static ValueKey<String> cartLineCheckbox(String lineId) =>
      ValueKey<String>('cart-line-checkbox-$lineId');

  static ValueKey<String> addressCard(String addressId) =>
      ValueKey<String>('address-card-$addressId');

  static ValueKey<String> addressMenu(String addressId) =>
      ValueKey<String>('address-menu-$addressId');

  static ValueKey<String> checkoutAddressOption(String addressId) =>
      ValueKey<String>('checkout-address-option-$addressId');

  static ValueKey<String> adminUserStatus(String status) =>
      ValueKey<String>('admin-user-status-$status');

  static ValueKey<String> orderLine(String orderId, int index) =>
      ValueKey<String>('order-line-$orderId:$index');
}
