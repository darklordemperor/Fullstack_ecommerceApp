// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get privacyPolicyTitle => 'Privacy policy';

  @override
  String privacyPolicyVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicyDraftNotice =>
      'Draft text: the operator must replace this with a reviewed privacy policy before release.';

  @override
  String get privacyPolicyCollectTitle => 'What we collect';

  @override
  String get privacyPolicyCollectBody =>
      'Your name, age, gender, email, profile photo, delivery addresses and phone numbers, orders and your notes to the shop, saved vouchers, loyalty points, returns and the photos in them, reviews and their photos, questions, chats with shops and the photos in them, reports, wishlist, followed shops, support messages and the photos in them, the products you view, the app language when you order, the devices you sign in on (model or browser, and when), your work for a shop and what you do there, and an identifier of your device for notifications.';

  @override
  String get privacyPolicyUseTitle => 'Why we use it';

  @override
  String get privacyPolicyUseBody =>
      'To run your account, deliver orders, take payments through our payment provider, handle refunds, returns and support, and keep the marketplace safe. We suggest products from the ones you viewed or saved, and from what many customers bought together; this stays inside the marketplace. At checkout we name the saved voucher that takes the most off. Your paid orders earn you loyalty points. We email you about your orders and notify you on your device; you can turn both off under Notifications. A few days after a delivery we remind you once to review what you bought, unless you turn that off there. When you leave products in your cart for a few days, we remind you once, which you can turn off there too. We also remind you once before loyalty points or saved vouchers expire, unless you turn that off there. Shops you follow can send you short news, at most two a week each, which you can also turn off there. When you change your email address, we send a code to the new one and tell the old one. When a new device signs in to your account, we always tell you in the app and, once your address is confirmed, by email. The app keeps pages you opened on your device to show them without a connection, until you sign out. Marketing messages are sent only if you agree.';

  @override
  String get privacyPolicyShareTitle => 'Who sees it';

  @override
  String get privacyPolicyShareBody =>
      'Sellers, and the staff they allow, see the name, address and phone number needed to deliver your order, your note to them, and what you write or send to them in a chat. Anyone who has the link to a photo can open it. If you share your wishlist by a link, anyone with the link sees its products, never your name. If you work for a shop, its owner sees your name, your email address and, for 90 days, what you did for the shop. Reviews and questions show your name. If someone reports a chat message, our team sees that message and its photo only. We do not sell your data.';

  @override
  String get privacyPolicyRightsTitle => 'Your rights';

  @override
  String get privacyPolicyRightsBody =>
      'You can see and correct your profile, download a copy of your data, withdraw marketing consent and delete your account from Profile > Privacy & data, and sign out your devices from Profile > Signed-in devices.';

  @override
  String get registerAcceptPrivacy => 'I have read and accept the privacy policy';

  @override
  String get registerAcceptPrivacyRequired => 'Accept the privacy policy to create an account';

  @override
  String get registerMarketingOptIn => 'Send me promotions and news (optional)';

  @override
  String get readPrivacyPolicy => 'Read the privacy policy';

  @override
  String get privacyPolicyOutdated =>
      'The privacy policy was updated. Update the app and try again.';

  @override
  String get privacySettingsTitle => 'Privacy & data';

  @override
  String privacyPolicyAccepted(String version) {
    return 'You accepted the privacy policy (version $version).';
  }

  @override
  String get privacyPolicyNeedsAcceptance => 'Please review and accept the current privacy policy.';

  @override
  String get acceptPrivacyPolicy => 'Accept privacy policy';

  @override
  String get marketingConsentTitle => 'Promotions and news';

  @override
  String get marketingConsentBody =>
      'Offers and marketplace news by email and notifications. You can turn this off at any time.';

  @override
  String get marketingConsentSaved => 'Your choice was saved.';

  @override
  String get exportDataTitle => 'Download my data';

  @override
  String get exportDataBody =>
      'A JSON file with your profile, addresses, orders, refunds, support tickets, reviews, wishlist, followed shops and notifications.';

  @override
  String get exportDataFailed => 'Could not prepare your data. Please try again.';

  @override
  String get privacySettingsLoadFailed => 'Could not load your privacy settings.';

  @override
  String get retry => 'Retry';

  @override
  String get insufficientStock =>
      'Not enough stock is available. Reduce the quantity and try again.';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountIntro => 'Deleting your account cannot be undone.';

  @override
  String get deleteAccountErased =>
      'Your profile, saved addresses, cart, wishlist, followed shops, support messages and notifications are deleted, and you are signed out everywhere.';

  @override
  String get deleteAccountKept =>
      'Past orders and reviews are kept for accounting and other shoppers, shown as \"Deleted user\" without your phone number.';

  @override
  String get deleteAccountBlockers =>
      'You cannot delete the account while an order is unpaid, being prepared or shipped, or a refund is in progress.';

  @override
  String get deleteAccountPasswordLabel => 'Password';

  @override
  String get deleteAccountConfirm => 'I understand that this cannot be undone';

  @override
  String get deleteAccountSubmit => 'Delete my account';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get deleteAccountOpenActivity => 'Finish or cancel open orders and refund requests first.';

  @override
  String get deleteAccountSeller =>
      'Seller accounts are closed through support. Please contact us.';

  @override
  String get deleteAccountAdmin => 'Admin accounts cannot be deleted from the app.';

  @override
  String get passwordIncorrect => 'Password is incorrect';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordIntro => 'Enter your account email and we will send a 6-digit code.';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get sendCode => 'Send code';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendCodeIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String codeSentTo(String email) {
    return 'If an account uses $email, a code is on its way. It expires in 10 minutes.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get codeInvalid => 'Enter the 6-digit code';

  @override
  String get codeIncorrect => 'The code is wrong or has expired. Request a new one if needed.';

  @override
  String get codeRecentlySent =>
      'A code was sent recently. Wait a minute before requesting another.';

  @override
  String get changeEmail => 'Use a different email';

  @override
  String get passwordResetDone => 'Password reset. Sign in with your new password.';

  @override
  String get verifyEmailTitle => 'Verify email';

  @override
  String verifyEmailIntro(String email) {
    return 'We will send a 6-digit code to $email.';
  }

  @override
  String get verifyEmailSent => 'Code sent. Check your inbox.';

  @override
  String get verifyEmailSubmit => 'Verify';

  @override
  String get emailVerifiedDone => 'Email verified';

  @override
  String get emailNotVerified => 'Email not verified';

  @override
  String get verifyEmailAction => 'Verify now';

  @override
  String get sellerApplyNeedsVerifiedEmail => 'Verify your email before applying as a seller.';

  @override
  String get addressBookTitle => 'Delivery addresses';

  @override
  String get addressAdd => 'Add address';

  @override
  String get addressNewTitle => 'New address';

  @override
  String get addressEditTitle => 'Edit address';

  @override
  String get addressEmptyTitle => 'No saved addresses';

  @override
  String get addressEmptyMessage => 'Add a delivery address to check out faster.';

  @override
  String get addressDefaultBadge => 'Default';

  @override
  String get addressNeedsReview => 'Add a phone number and full address details';

  @override
  String get addressComplete => 'Complete';

  @override
  String get addressSetDefault => 'Set as default';

  @override
  String get addressEdit => 'Edit';

  @override
  String get addressDelete => 'Delete';

  @override
  String get addressDeleteConfirmTitle => 'Delete this address?';

  @override
  String get addressDeleteConfirmMessage => 'Orders already placed keep their delivery address.';

  @override
  String get addressCancel => 'Cancel';

  @override
  String get addressDeleted => 'Address deleted';

  @override
  String get addressSaved => 'Address saved';

  @override
  String get addressSave => 'Save address';

  @override
  String get addressActions => 'Address actions';

  @override
  String get addressRecipientLabel => 'Recipient name';

  @override
  String get addressPhoneLabel => 'Phone number';

  @override
  String get addressPhoneHint => 'e.g. 0812345678';

  @override
  String get addressLine1Label => 'House no., building, street';

  @override
  String get addressLine2Label => 'More details (optional)';

  @override
  String get addressSubdistrictLabel => 'Subdistrict';

  @override
  String get addressDistrictLabel => 'District';

  @override
  String get addressProvinceLabel => 'Province';

  @override
  String get addressPostalCodeLabel => 'Postal code';

  @override
  String get addressMakeDefaultLabel => 'Use as my default address';

  @override
  String get addressRequiredError => 'Required';

  @override
  String get addressPhoneError => 'Enter a Thai phone number, e.g. 0812345678';

  @override
  String get addressPostalCodeError => 'Enter a 5-digit postal code';

  @override
  String get addressBookFull => 'You can save up to 10 addresses.';

  @override
  String get addressRetry => 'Try again';

  @override
  String get checkoutDeliverTo => 'Deliver to';

  @override
  String get checkoutChangeAddress => 'Change';

  @override
  String get checkoutChooseAddress => 'Choose a delivery address';

  @override
  String get checkoutManageAddresses => 'Manage addresses';

  @override
  String get checkoutAddressRequired => 'Add a delivery address before placing your order.';

  @override
  String get checkoutLegacyAddressHint =>
      'Save it as a full address with a phone number for smoother delivery.';

  @override
  String get increaseQuantity => 'Increase quantity';

  @override
  String get decreaseQuantity => 'Decrease quantity';

  @override
  String get appTitle => 'ShopApp';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get language => 'Language';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get english => 'English';

  @override
  String get thai => 'Thai';

  @override
  String get search => 'Search';

  @override
  String get refresh => 'Refresh';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get sellerDashboard => 'Seller Dashboard';

  @override
  String get users => 'Users';

  @override
  String get products => 'Products';

  @override
  String get orders => 'Orders';

  @override
  String get noResults => 'No matching results';

  @override
  String get deleteProductTitle => 'Delete product?';

  @override
  String get deleteProductMessage =>
      'This removes the product from the store. This action cannot be undone.';

  @override
  String get banUserTitle => 'Ban this user?';

  @override
  String get banUserMessage =>
      'The user will no longer be able to use the marketplace until an admin unbans them.';

  @override
  String get unbanUserTitle => 'Unban this user?';

  @override
  String get unbanUserMessage => 'The user will regain access to the marketplace.';

  @override
  String get stockReservation => 'Stock reservation';

  @override
  String reservationStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'reserved': 'Reserved',
      'committed': 'Confirmed',
      'released': 'Released',
      'mixed': 'Partially updated',
      'unavailable': 'Unavailable',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String reservationExpiresAt(String time) {
    return 'Reserved until $time';
  }

  @override
  String reservationTimeRemaining(String time) {
    return 'Time remaining: $time';
  }

  @override
  String get reservationExpiredRefreshing => 'Reservation expired — checking payment status…';

  @override
  String reservationLineStatus(int quantity, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      quantity,
      locale: localeName,
      other: '$quantity items · $status',
      one: '1 item · $status',
    );
    return '$_temp0';
  }

  @override
  String get noInventoryMovements => 'No inventory movements yet';

  @override
  String get inventoryMovementEmptyMessage =>
      'Reservations, releases, and payment confirmations will appear here.';

  @override
  String inventoryMovementType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'reserved': 'Reserved',
      'committed': 'Payment confirmed',
      'released': 'Released',
      'other': 'Stock updated',
    });
    return '$_temp0';
  }

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get changePasswordIntro => 'Changing your password signs you out on every other device.';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmNewPasswordLabel => 'Confirm new password';

  @override
  String get passwordPolicyHint => 'At least 8 characters, with a letter and a number';

  @override
  String get passwordPolicyError => 'Use at least 8 characters, including a letter and a number';

  @override
  String get currentPasswordRequired => 'Enter your current password';

  @override
  String get currentPasswordIncorrect => 'Current password is incorrect';

  @override
  String get passwordUnchanged => 'Choose a password different from your current one';

  @override
  String get passwordsMustMatch => 'Passwords must match';

  @override
  String get passwordChanged => 'Password changed. Other devices have been signed out.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String inventoryDelta(String delta) {
    return 'Available stock change $delta';
  }

  @override
  String get unpaidOrderTitle => 'Complete your payment';

  @override
  String get unpaidOrderBody =>
      'Pay before the stock reservation expires, or cancel to release the items.';

  @override
  String get payAgainButton => 'Pay now';

  @override
  String get cancelOrderButton => 'Cancel order';

  @override
  String get cancelOrderConfirmTitle => 'Cancel this order?';

  @override
  String get cancelOrderConfirmBody =>
      'The reserved items go back on sale and any coupon you used is returned.';

  @override
  String cancelOrderConfirmMultiple(int count) {
    return 'This checkout created $count orders from different shops. All of them will be cancelled.';
  }

  @override
  String get cancelOrderKeep => 'Keep order';

  @override
  String ordersCancelled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders cancelled',
      one: 'Order cancelled',
    );
    return '$_temp0';
  }

  @override
  String get payAgainSucceeded => 'Payment submitted. This page updates when it is confirmed.';

  @override
  String get payAgainSheetClosed =>
      'Payment not completed. You can pay again before the reservation expires.';

  @override
  String get orderNotPending => 'This order is no longer awaiting payment. It has been refreshed.';

  @override
  String get paymentInProgress =>
      'Your payment is already being processed. This order updates when it completes.';

  @override
  String get reservationExpiredCancelled => 'The reservation expired and the order was cancelled.';

  @override
  String get imageTooLarge => 'That photo is too large. Choose one under 10 MB.';

  @override
  String get imageUploading => 'Uploading photo…';

  @override
  String get imageUploadFailed => 'The photo could not be uploaded. Try again.';

  @override
  String get shippingLabel => 'Shipping';

  @override
  String get shippingFree => 'Free';

  @override
  String get shippingCalculating => 'Calculating…';

  @override
  String get shippingFeeField => 'Shipping fee per order (THB)';

  @override
  String get shippingFeeHelp => '0 ships free. Charged once per order from your shop.';

  @override
  String get freeShippingMinField => 'Free shipping from (THB)';

  @override
  String get freeShippingMinHelp =>
      'Orders with at least this much merchandise ship free. Leave 0 to always charge.';

  @override
  String get shippingFeeInvalid => 'Enter 0 to 1,000 baht.';

  @override
  String get freeShippingMinInvalid => 'Enter 0 to 1,000,000 baht.';

  @override
  String get orderTimelineTitle => 'Order progress';

  @override
  String get orderTimelinePlaced => 'Order placed';

  @override
  String get orderTimelinePaid => 'Payment confirmed';

  @override
  String get orderTimelineProcessing => 'Shop is preparing your order';

  @override
  String get orderTimelineShipped => 'Shipped';

  @override
  String get orderTimelineDelivered => 'Delivered';

  @override
  String get orderTimelineCancelled => 'Cancelled';

  @override
  String get orderTimelineRefunded => 'Refunded';

  @override
  String get orderTimelineDone => 'Done';

  @override
  String get orderTimelineWaiting => 'Not yet';

  @override
  String get copyTrackingNumber => 'Copy tracking number';

  @override
  String get trackingCopied => 'Tracking number copied';

  @override
  String get sellerShipTo => 'Ship to';

  @override
  String get copyDeliveryDetails => 'Copy delivery details';

  @override
  String get deliveryDetailsCopied => 'Delivery details copied';

  @override
  String get revenue => 'Revenue';

  @override
  String get approveSeller => 'Approve seller';

  @override
  String get unbanUser => 'Unban user';

  @override
  String get banUser => 'Ban user';

  @override
  String get tryAnotherSearchOrPullDown => 'Try another search or pull down to refresh.';

  @override
  String get unban => 'Unban';

  @override
  String get ban => 'Ban';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get signInToContinueShopping => 'Sign in to continue shopping.';

  @override
  String get email => 'Email';

  @override
  String get required => 'Required';

  @override
  String get password => 'Password';

  @override
  String get signingIn => 'Signing in...';

  @override
  String get twoFactorCode => 'Authenticator or recovery code';

  @override
  String get twoFactorCodeHelp => 'Your account uses two-step sign-in';

  @override
  String get twoFactorCodeInvalid =>
      'That code is wrong or was already used. Wait for the next one.';

  @override
  String get login => 'Login';

  @override
  String get donTHaveAnAccountRegister => 'Don\'t have an account? Register';

  @override
  String get createAccount => 'Create Account';

  @override
  String get buyerAccount => 'Buyer account';

  @override
  String get createYourShoppingProfile => 'Create your shopping profile.';

  @override
  String get personalDetails => 'Personal details';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get changeProfilePhoto => 'Change profile photo';

  @override
  String get gallery => 'Gallery';

  @override
  String get camera => 'Camera';

  @override
  String get name => 'Name';

  @override
  String get lastname => 'Lastname';

  @override
  String get age => 'Age';

  @override
  String get mustBeAtLeast18 => 'Must be at least 18';

  @override
  String get gender => 'Gender';

  @override
  String get deliveryAddress => 'Delivery address';

  @override
  String get signInDetails => 'Sign-in details';

  @override
  String get validEmailRequired => 'Valid email required';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get creating => 'Creating...';

  @override
  String get createAccountButton => 'Create account';

  @override
  String get alreadyHaveAnAccountLogin => 'Already have an account? Login';

  @override
  String get accountCreatedYouAreSignedIn => 'Account created. You are signed in.';

  @override
  String get registrationFailed => 'Registration failed';

  @override
  String get myCart => 'My Cart';

  @override
  String get yourCartIsEmpty => 'Your cart is empty';

  @override
  String get addProductsFromTheHomeScreen =>
      'Add products from the home screen when you are ready.';

  @override
  String get remove => 'Remove';

  @override
  String get all => 'All';

  @override
  String get userStatusAll => 'All users';

  @override
  String get userStatusActive => 'Active';

  @override
  String get userStatusBanned => 'Banned';

  @override
  String get userStatusAdmins => 'Admins';

  @override
  String get total => 'Total';

  @override
  String get checkout => 'Checkout';

  @override
  String get paymentDidNotFinishButYour =>
      'Payment did not finish, but your order was created. Open it to retry or check its status.';

  @override
  String get viewOrder => 'View order';

  @override
  String get paymentSubmittedOrderStatusUpdatesAfter =>
      'Payment submitted. Order status updates after confirmation.';

  @override
  String deliveryEstimate(String days) {
    return 'Arrives $days';
  }

  @override
  String namedDeliveryEstimate(String shop, String days) {
    return '$shop: arrives $days';
  }

  @override
  String deliveryDayRange(String from, String until) {
    return '$from – $until';
  }

  @override
  String get deliveryTimesTitle => 'Delivery times';

  @override
  String get deliveryTimesHelp =>
      'Customers see between which days an order should arrive. Packing days skip your days off; days on the way count every day. Leave all three empty to show no dates.';

  @override
  String get packingDaysField => 'Working days until you hand over the parcel';

  @override
  String packingDaysInvalid(int days) {
    return 'Enter 0 to $days days.';
  }

  @override
  String get deliveryMinDaysField => 'Shortest delivery, in days';

  @override
  String get deliveryMaxDaysField => 'Longest delivery, in days';

  @override
  String deliveryDaysInvalid(int days) {
    return 'Enter 1 to $days days.';
  }

  @override
  String get deliveryMaxBelowMin => 'The longest delivery cannot be below the shortest.';

  @override
  String get standardDelivery => 'Standard Delivery';

  @override
  String get domesticShipping => 'Domestic shipping';

  @override
  String get free => 'Free';

  @override
  String get payment => 'Payment';

  @override
  String get secureCashlessPayment => 'Secure cashless payment';

  @override
  String get nothingToCheckout => 'Nothing to checkout';

  @override
  String get addAProductBeforePlacingAn => 'Add a product before placing an order.';

  @override
  String get seller => 'Seller';

  @override
  String get shopAndPlatformVouchers => 'Shop and platform vouchers';

  @override
  String get shopVoucher => 'Shop voucher';

  @override
  String get platformVoucher => 'Platform voucher';

  @override
  String get applyVouchers => 'Apply vouchers';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get placeOrderPay => 'Place order & pay';

  @override
  String get notifications => 'Notifications';

  @override
  String get readAll => 'Read all';

  @override
  String get noNotifications => 'No notifications';

  @override
  String get paymentAndShippingUpdatesWillAppear =>
      'Payment and shipping updates will appear here.';

  @override
  String get refundRequests => 'Refund requests';

  @override
  String get noRefundRequests => 'No refund requests';

  @override
  String get eligibleDeliveredOrdersCanBeRequested =>
      'Eligible delivered orders can be requested from order details.';

  @override
  String get refundProcessing => 'Refund processing';

  @override
  String get refundCompleted => 'Refund completed';

  @override
  String get refundNeedsAttention => 'Refund needs attention';

  @override
  String get requestRejected => 'Request rejected';

  @override
  String get underManualReview => 'Under manual review';

  @override
  String get requestReceived => 'Request received';

  @override
  String get thePaymentProviderIsProcessingYour =>
      'The payment provider is processing your refund. This page refreshes automatically.';

  @override
  String get theProviderConfirmedYourRefund => 'The provider confirmed your refund.';

  @override
  String get theProviderCouldNotCompleteThis =>
      'The provider could not complete this refund. Support can review it without charging you again.';

  @override
  String get theRequestDidNotMeetThe => 'The request did not meet the refund policy.';

  @override
  String get weWillNotifyYouWhenThe => 'We will notify you when the review status changes.';

  @override
  String get customerSupport => 'Customer support';

  @override
  String get newTicket => 'New ticket';

  @override
  String get noSupportTickets => 'No support tickets';

  @override
  String get createATicketWhenYouNeed =>
      'Create a ticket when you need help with an order or account.';

  @override
  String get wishlist => 'Wishlist';

  @override
  String get yourWishlistIsEmpty => 'Your wishlist is empty';

  @override
  String get saveProductsHereSoYouCan => 'Save products here so you can find them quickly.';

  @override
  String get profile => 'Profile';

  @override
  String get cart => 'Cart';

  @override
  String get discoverProducts => 'Discover products';

  @override
  String get curatedPicksFromTrustedSellers => 'Curated picks from trusted sellers.';

  @override
  String get searchProducts => 'Search products';

  @override
  String get noProductsYet => 'No products yet';

  @override
  String get productsWillAppearHereAfterSellers =>
      'Products will appear here after sellers add them.';

  @override
  String get customer => 'Customer';

  @override
  String get home => 'Home';

  @override
  String get following => 'Following';

  @override
  String get myOrders => 'My Orders';

  @override
  String get customerSupportMenu => 'Customer Support';

  @override
  String get refundRequestsMenu => 'Refund Requests';

  @override
  String get preferences => 'Preferences';

  @override
  String get logout => 'Logout';

  @override
  String get recentlyViewed => 'Recently viewed';

  @override
  String get noOrdersYet => 'No orders yet';

  @override
  String get placedOrdersWillAppearHerePull =>
      'Placed orders will appear here. Pull down to refresh.';

  @override
  String get orderDetails => 'Order Details';

  @override
  String get thisPageRefreshesWhilePaymentConfirmation =>
      'This page refreshes while payment confirmation is pending.';

  @override
  String get pullDownAtAnyTimeTo => 'Pull down at any time to refresh this order.';

  @override
  String get requestRefund => 'Request refund';

  @override
  String get refundRequestSubmitted => 'Refund request submitted';

  @override
  String get productDetail => 'Product Detail';

  @override
  String get removeFromWishlist => 'Remove from wishlist';

  @override
  String get addToWishlist => 'Add to wishlist';

  @override
  String get stock => 'Stock';

  @override
  String get chooseAnOption => 'Choose an option';

  @override
  String get selectAnAvailableOptionBeforePurchasing =>
      'Select an available option before purchasing.';

  @override
  String get description => 'Description';

  @override
  String get noProductDescriptionHasBeenAdded => 'No product description has been added yet.';

  @override
  String get addedToCart => 'Added to cart';

  @override
  String get chooseAnOptionToContinue => 'Choose an option to continue';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get buyNow => 'Buy Now';

  @override
  String get verifiedReviews => 'Verified reviews';

  @override
  String get noReviewsYet => 'No reviews yet.';

  @override
  String get saveProfile => 'Save Profile';

  @override
  String get notSet => 'Not set';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get applyAsSeller => 'Apply as Seller';

  @override
  String get sellerApplicationPending => 'Seller application pending';

  @override
  String get pleaseCompleteNameAgeAndGender => 'Please complete name, age, and gender.';

  @override
  String get shopName => 'Shop Name';

  @override
  String get shopLocation => 'Shop Location';

  @override
  String get taxPayerNumber => 'Tax Payer Number';

  @override
  String get yourApplicationWillBeReviewedThis =>
      'Your application will be reviewed. This is for verification purposes.';

  @override
  String get submit => 'Submit';

  @override
  String get applicationSubmitted => 'Application submitted';

  @override
  String get orderUpdated => 'Order updated';

  @override
  String get couponUpdated => 'Coupon updated';

  @override
  String get stockLedger => 'Stock ledger';

  @override
  String get coupons => 'Coupons';

  @override
  String get product => 'Product';

  @override
  String get createYourFirstProductToStart => 'Create your first product to start selling.';

  @override
  String get createProduct => 'Create product';

  @override
  String get ordersFromCustomersWillAppearHere => 'Orders from customers will appear here.';

  @override
  String get deleteProduct => 'Delete product?';

  @override
  String get thisProductWillBeRemovedFrom => 'This product will be removed from your shop.';

  @override
  String get shopVouchers => 'Shop vouchers';

  @override
  String get createSellerFundedOffersAndControl =>
      'Create seller-funded offers and control when customers can use them.';

  @override
  String get create => 'Create';

  @override
  String get noCouponsYet => 'No coupons yet';

  @override
  String get createAShopVoucherToReward => 'Create a shop voucher to reward customers.';

  @override
  String get pause => 'Pause';

  @override
  String get activate => 'Activate';

  @override
  String get createShopVoucher => 'Create shop voucher';

  @override
  String get couponCode => 'Coupon code';

  @override
  String get discountType => 'Discount type';

  @override
  String get percent => 'Percent';

  @override
  String get fixedAmount => 'Fixed amount';

  @override
  String get discountPercent => 'Discount percent';

  @override
  String get discountAmountThb => 'Discount amount (THB)';

  @override
  String get minimumSpendThb => 'Minimum spend (THB)';

  @override
  String get usageLimit => 'Usage limit';

  @override
  String get startProcessing => 'Start processing';

  @override
  String get addTrackingShip => 'Add tracking & ship';

  @override
  String get markDelivered => 'Mark delivered';

  @override
  String get shippingDetails => 'Shipping details';

  @override
  String get carrier => 'Carrier';

  @override
  String get trackingNumber => 'Tracking number';

  @override
  String get shipOrder => 'Ship order';

  @override
  String get createProductTitle => 'Create Product';

  @override
  String get editProduct => 'Edit Product';

  @override
  String get editStorefront => 'Edit storefront';

  @override
  String get productName => 'Product name';

  @override
  String get enterAProductName => 'Enter a product name.';

  @override
  String get describeTheProductInAtLeast => 'Describe the product in at least 10 characters.';

  @override
  String get price => 'Price';

  @override
  String get enterAPriceGreaterThan0 => 'Enter a price greater than 0.';

  @override
  String get priceCannotBeOverMax => 'Price cannot be over ฿1,000,000.';

  @override
  String get stockQuantity => 'Stock quantity';

  @override
  String get enterAvailableStock => 'Enter available stock.';

  @override
  String get stockCannotBeOver99 => 'Stock cannot be over 99.';

  @override
  String get category => 'Category';

  @override
  String get productImages => 'Product images';

  @override
  String get addAtLeastOneImage => 'Add at least one image';

  @override
  String get chooseAProductPhotoFromYour =>
      'Choose a product photo from your gallery or take one with the camera.';

  @override
  String get saving => 'Saving...';

  @override
  String get saveProduct => 'Save product';

  @override
  String get addAtLeastOneProductImage => 'Add at least one product image.';

  @override
  String get unableToSaveProductPleaseCheck =>
      'Unable to save product. Please check the product details.';

  @override
  String orderStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'pending_payment': 'Awaiting payment',
      'paid': 'Paid',
      'processing': 'Processing',
      'shipped': 'Shipped',
      'delivered': 'Delivered',
      'cancelled': 'Cancelled',
      'refunded': 'Refunded',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String paymentStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'pending': 'Payment pending',
      'paid': 'Payment confirmed',
      'failed': 'Payment failed',
      'cancelled': 'Payment cancelled',
      'refunded': 'Payment refunded',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String genderName(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'Female': 'Female',
      'Male': 'Male',
      'Other': 'Other',
      'other': '$gender',
    });
    return '$_temp0';
  }

  @override
  String roleName(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'customer': 'Customer',
      'seller': 'Seller',
      'admin': 'Admin',
      'other': '$role',
    });
    return '$_temp0';
  }

  @override
  String sellerStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'approved': 'Approved',
      'pending': 'Pending review',
      'none': 'None',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String get navigateBack => 'Back';

  @override
  String get loadFailedTitle => 'Unable to load this right now';

  @override
  String get tryAgain => 'Try again';

  @override
  String get errorSignInAgain => 'Please sign in again to continue.';

  @override
  String get errorConnection =>
      'Please check that the backend is running and your device has a connection.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get cameraPermissionRequired => 'Camera permission is required to take a photo.';

  @override
  String get photoPermissionRequired => 'Photo permission is required to choose an image.';

  @override
  String get reply => 'Reply';

  @override
  String get createSupportTicket => 'Create support ticket';

  @override
  String get supportTopicOrder => 'Order';

  @override
  String get supportTopicAccount => 'Account';

  @override
  String get supportTopicOther => 'Other';

  @override
  String get send => 'Send';

  @override
  String get sortMostRelevant => 'Most relevant';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortTopRated => 'Top rated';

  @override
  String get sortMostPopular => 'Most popular';

  @override
  String get anyPrice => 'Any price';

  @override
  String get sortLabel => 'Sort';

  @override
  String get sortPriceLowToHigh => 'Price: low to high';

  @override
  String get sortPriceHighToLow => 'Price: high to low';

  @override
  String get priceUnder1000 => 'Under ฿1,000';

  @override
  String get priceOver5000 => 'Over ฿5,000';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String catalogPageSummary(int page, int totalPages, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Page $page of $totalPages • $total products',
      one: 'Page $page of $totalPages • 1 product',
    );
    return '$_temp0';
  }

  @override
  String get submitRequest => 'Submit request';

  @override
  String get writeAReview => 'Write a review';

  @override
  String get viewShop => 'View shop';

  @override
  String get verifiedPurchase => 'Verified';

  @override
  String get couponVisibilityEveryone => 'Everyone';

  @override
  String get couponVisibilityCodeOnly => 'Code only';

  @override
  String get noPaidSalesInPeriod => 'No paid sales in this period';

  @override
  String get noDailySalesYet => 'No daily sales yet';

  @override
  String get addVariant => 'Add variant';

  @override
  String get saveStorefront => 'Save storefront';

  @override
  String get storefrontProfile => 'Storefront profile';

  @override
  String get sortBestselling => 'Bestselling';

  @override
  String get shopPolicies => 'Shop policies';

  @override
  String get returnsPolicy => 'Returns';

  @override
  String get reviewSignInToReview => 'Sign in to review';

  @override
  String get reviewCheckingPurchase => 'Checking purchase';

  @override
  String get reviewCheckAgain => 'Check again';

  @override
  String get reviewDeliveredOrdersOnly => 'Delivered orders only';

  @override
  String get reviewWriteReview => 'Write review';

  @override
  String get reviewAccessSignedOut =>
      'Sign in and we will verify that this product was delivered to you.';

  @override
  String get reviewAccessChecking => 'Checking your delivered orders before enabling reviews.';

  @override
  String get reviewAccessFailed =>
      'Review access could not be verified. The form stays locked until the check succeeds.';

  @override
  String get reviewAccessEligible => 'Your delivered purchase is verified.';

  @override
  String get reviewAccessLocked =>
      'You can review this product after an order containing it is marked delivered.';

  @override
  String get loadMore => 'Load more';

  @override
  String get loadMoreFailed => 'Could not load more. Check your connection and try again.';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String unitsSoldCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units sold',
      one: '1 unit sold',
    );
    return '$_temp0';
  }

  @override
  String orderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '1 order',
    );
    return '$_temp0';
  }

  @override
  String savedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved',
      one: '1 saved',
    );
    return '$_temp0';
  }

  @override
  String viewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views',
      one: '1 view',
    );
    return '$_temp0';
  }

  @override
  String stockCount(int count) {
    return 'Stock $count';
  }

  @override
  String lineQuantity(int count) {
    return '× $count';
  }

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get outOfStockHint =>
      'This item is sold out right now. Check back later or browse similar products.';

  @override
  String get restockAlertNotifyMe => 'Notify me when it\'s back';

  @override
  String get restockAlertSubscribed => 'We\'ll notify you when it\'s back in stock.';

  @override
  String get restockAlertCancel => 'Cancel';

  @override
  String get restockAlertInStock => 'This product is back in stock. You can buy it now.';

  @override
  String get productQuestionsTitle => 'Questions & answers';

  @override
  String get askAQuestion => 'Ask a question';

  @override
  String get noProductQuestionsYet =>
      'No questions yet. Ask the seller anything about this product.';

  @override
  String get questionAwaitingAnswer => 'Waiting for the seller to answer';

  @override
  String get sellerAnswerLabel => 'Seller\'s answer';

  @override
  String questionAskedBy(String name) {
    return 'Asked by $name';
  }

  @override
  String get questionFieldLabel => 'Your question';

  @override
  String get questionFieldHint => '10 to 500 characters';

  @override
  String get questionPosted => 'Question posted. The seller will be notified.';

  @override
  String get answerQuestion => 'Answer';

  @override
  String get editAnswer => 'Edit answer';

  @override
  String get answerFieldLabel => 'Your answer';

  @override
  String get answerSaved => 'Answer saved. The shopper will be notified.';

  @override
  String get sellerQuestionsTab => 'Questions';

  @override
  String get noSellerQuestions => 'No questions from shoppers yet.';

  @override
  String get questionInvalidLength => 'Questions need 10 to 500 characters and answers 2 to 1,000.';

  @override
  String get ownProductQuestion => 'You can\'t ask about your own product.';

  @override
  String get tooManyOpenQuestions =>
      'Wait for the seller to answer your earlier questions on this product.';

  @override
  String get downloadReceipt => 'Download receipt';

  @override
  String get receiptUnavailable => 'A receipt is available once the order is paid.';

  @override
  String get adminSupportTab => 'Support';

  @override
  String get adminRefundsTab => 'Refunds';

  @override
  String get adminQuestionsTab => 'Questions';

  @override
  String get adminFilterAll => 'All';

  @override
  String get ticketStatusOpen => 'Open';

  @override
  String get ticketStatusInProgress => 'In progress';

  @override
  String get ticketStatusResolved => 'Resolved';

  @override
  String get ticketStatusClosed => 'Closed';

  @override
  String get ticketPriorityLow => 'Low';

  @override
  String get ticketPriorityNormal => 'Normal';

  @override
  String get ticketPriorityHigh => 'High';

  @override
  String get ticketPriorityUrgent => 'Urgent';

  @override
  String get ticketStatusLabel => 'Status';

  @override
  String get ticketPriorityLabel => 'Priority';

  @override
  String get supportAuthorCustomer => 'Customer';

  @override
  String get supportAuthorSupport => 'Support';

  @override
  String get adminReplyHint => 'Reply to the customer';

  @override
  String get adminReplyRequired => 'Write a reply first.';

  @override
  String get adminSendReply => 'Send reply';

  @override
  String get adminSaveTicket => 'Save status';

  @override
  String get noAdminSupportTickets => 'No support tickets match.';

  @override
  String get adminReplySent => 'Reply sent.';

  @override
  String get adminTicketSaved => 'Ticket updated.';

  @override
  String adminRefundOrder(String orderId) {
    return 'Order $orderId';
  }

  @override
  String adminRefundRisk(int score) {
    return 'Risk $score';
  }

  @override
  String adminRefundProvider(String status) {
    return 'Provider status: $status';
  }

  @override
  String get adminRefundNoteLabel => 'Note to the customer';

  @override
  String get adminApproveRefund => 'Approve';

  @override
  String get adminRejectRefund => 'Reject';

  @override
  String get adminRecheckRefund => 'Recheck provider';

  @override
  String get adminRecheckNote =>
      'Recheck only reads the provider\'s refund. It never refunds twice.';

  @override
  String get adminApproveRefundTitle => 'Approve this refund?';

  @override
  String adminApproveRefundMessage(String amount) {
    return 'The payment provider will refund $amount to the customer.';
  }

  @override
  String get adminRejectRefundTitle => 'Reject this refund?';

  @override
  String get adminRejectRefundMessage => 'The customer sees your note.';

  @override
  String get noAdminRefunds => 'No refund requests match.';

  @override
  String get adminRefundApproved => 'Refund approved. The provider is processing it.';

  @override
  String get adminRefundRejected => 'Refund rejected.';

  @override
  String get adminRefundRecheckScheduled => 'Provider recheck scheduled.';

  @override
  String get noAdminQuestions => 'No product questions match.';

  @override
  String get adminRemoveQuestion => 'Remove';

  @override
  String get adminRemoveQuestionTitle => 'Remove this question?';

  @override
  String get adminRemoveQuestionMessage =>
      'It disappears from the product page. The asker is told the reason; the removal is recorded in the audit log.';

  @override
  String get adminQuestionRemoved => 'Question removed.';

  @override
  String get noAdminFlashSales => 'No flash sales match.';

  @override
  String get adminCancelFlashSaleTitle => 'Cancel this flash sale?';

  @override
  String get adminCancelFlashSaleMessage =>
      'The product goes back to its regular price. The cancellation is recorded in the audit log.';

  @override
  String get adminKeepIt => 'Keep it';

  @override
  String get sellerPayoutsTab => 'Payouts';

  @override
  String get payoutPending => 'Pending';

  @override
  String get payoutAvailable => 'Available';

  @override
  String get payoutPaidOut => 'Paid out';

  @override
  String payoutOwed(String amount) {
    return 'You owe $amount: a refund reversed a sale already paid out. It comes off your next payout.';
  }

  @override
  String payoutTerms(String percent, int days) {
    return '$percent% commission on items · paid out $days days after delivery';
  }

  @override
  String get payoutAccountTitle => 'Payout account';

  @override
  String get payoutAccountMissing => 'Add the bank account the marketplace pays you into.';

  @override
  String get payoutAccountAdd => 'Add account';

  @override
  String get payoutAccountChange => 'Change';

  @override
  String get payoutBankName => 'Bank';

  @override
  String get payoutAccountName => 'Account name';

  @override
  String get payoutAccountNumber => 'Account number';

  @override
  String get payoutAccountSaved => 'Payout account saved.';

  @override
  String get payoutNameRule => 'Enter 2–80 characters';

  @override
  String get payoutNumberRule => 'Enter 6–20 digits';

  @override
  String get invalidPayoutAccount =>
      'Check the account: bank and account name need 2–80 characters, the number 6–20 digits.';

  @override
  String get payoutLedgerTitle => 'Activity';

  @override
  String get noPayoutActivity => 'Delivered orders appear here with their commission.';

  @override
  String ledgerSale(String order) {
    return 'Sale · order $order';
  }

  @override
  String ledgerReversal(String order) {
    return 'Refund · order $order';
  }

  @override
  String ledgerPayout(String reference) {
    return 'Payout · $reference';
  }

  @override
  String ledgerBreakdown(String items, String commission, String shipping) {
    return 'Items $items · commission $commission · shipping $shipping';
  }

  @override
  String ledgerAvailableOn(String date) {
    return 'Available $date';
  }

  @override
  String get flashSaleTitle => 'Flash sale';

  @override
  String flashSaleEndsIn(String time) {
    return 'Ends in $time';
  }

  @override
  String get flashSaleEnded => 'Flash sale ended';

  @override
  String flashSaleDaysClock(int days, String clock) {
    return '${days}d $clock';
  }

  @override
  String flashSaleUnitsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left at this price',
      one: '1 left at this price',
    );
    return '$_temp0';
  }

  @override
  String flashSalePerCustomer(int count) {
    return 'Limit $count per customer';
  }

  @override
  String flashSaleRegularPrice(String price) {
    return 'Regular price $price';
  }

  @override
  String flashSaleSeeAll(String time) {
    return 'Flash sale ends in $time';
  }

  @override
  String get sellerFlashSalesTab => 'Flash sales';

  @override
  String get noSellerFlashSales =>
      'No flash sales yet. Start one to sell a few units at a discount for a limited time.';

  @override
  String get newFlashSale => 'New flash sale';

  @override
  String get flashSaleProductLabel => 'Product';

  @override
  String get flashSaleDiscountLabel => 'Discount (%)';

  @override
  String get flashSaleUnitsLabel => 'Units at the sale price';

  @override
  String get flashSalePerCustomerLabel => 'Limit per customer';

  @override
  String get flashSaleStartNow => 'Start now';

  @override
  String get flashSaleStartLater => 'Start later';

  @override
  String flashSaleStartsAt(String time) {
    return 'Starts $time';
  }

  @override
  String get flashSaleDurationLabel => 'Runs for';

  @override
  String flashSaleHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String flashSaleDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String flashSaleNumberRange(int min, int max) {
    return 'Enter $min–$max';
  }

  @override
  String get flashSaleNoProducts => 'Add a product before starting a flash sale.';

  @override
  String get scheduleFlashSale => 'Save flash sale';

  @override
  String get cancelFlashSale => 'Cancel sale';

  @override
  String get flashSaleSaved => 'Flash sale saved.';

  @override
  String get flashSaleCancelledMessage => 'Flash sale cancelled.';

  @override
  String flashSaleSold(int sold, int total) {
    return '$sold of $total sold';
  }

  @override
  String get flashSaleStatusScheduled => 'Scheduled';

  @override
  String get flashSaleStatusActive => 'Running';

  @override
  String get flashSaleStatusSoldOut => 'Sold out';

  @override
  String get flashSaleStatusEnded => 'Ended';

  @override
  String get flashSaleStatusCancelled => 'Cancelled';

  @override
  String get flashSaleLimit =>
      'You can\'t buy that many at the flash sale price. Lower the quantity.';

  @override
  String get flashSaleOverlap => 'This product already has a flash sale at that time.';

  @override
  String get invalidFlashSale =>
      'Check the sale: 5–90% off, 15 minutes to 7 days, starting within 30 days, at most 10 per customer.';

  @override
  String get flashSaleClosed => 'This flash sale has already ended or been cancelled.';

  @override
  String restockWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers waiting',
      one: '1 customer waiting',
    );
    return '$_temp0';
  }

  @override
  String get loadingContent => 'Loading';

  @override
  String get analytics => 'Analytics';

  @override
  String get revenue30Days => '30-day revenue';

  @override
  String get paidOrders => 'Paid orders';

  @override
  String get unitsSold => 'Units sold';

  @override
  String get averageOrder => 'Average order';

  @override
  String get lowStock => 'Low stock';

  @override
  String get topProducts => 'Top products';

  @override
  String get dailyPerformance => 'Daily performance';

  @override
  String get promotionDiscount => 'Promotion discount';

  @override
  String promotionWithCode(String code) {
    return 'Promotion ($code)';
  }

  @override
  String get pushSettingsTitle => 'Push notification preferences';

  @override
  String get pushSettingsSubtitle =>
      'Choose which alerts reach this device. Your in-app inbox always receives every update.';

  @override
  String get pushSettingsSaved => 'Notification preferences saved.';

  @override
  String get pushSettingsLoadFailed => 'Could not load notification preferences.';

  @override
  String get pushCategoryOrdersTitle => 'Orders, refunds & support';

  @override
  String get pushCategoryOrdersBody =>
      'Payment confirmations, shipping updates, refund decisions and support replies.';

  @override
  String get pushCategoryStockAlertsTitle => 'Stock alerts';

  @override
  String get pushCategoryStockAlertsBody =>
      'When a sold-out product you subscribed to is available again, and for sellers when a product runs low.';

  @override
  String get pushCategoryQuestionsTitle => 'Questions & chats';

  @override
  String get pushCategoryQuestionsBody =>
      'Answers to your questions, new customer questions for sellers, and chat messages.';

  @override
  String get pushCategoryShopsTitle => 'Followed shops';

  @override
  String get pushCategoryShopsBody => 'New products, vouchers and rewards from shops you follow.';

  @override
  String get pushOpenAction => 'Open';

  @override
  String get reviewRatingLabel => 'Rating';

  @override
  String reviewStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get reviewTitleLabel => 'Title';

  @override
  String get reviewBodyLabel => 'Review';

  @override
  String get reviewTitleRule => 'Use at least 3 characters.';

  @override
  String get reviewBodyRule => 'Use at least 10 characters.';

  @override
  String get reviewAddPhoto => 'Add photo';

  @override
  String reviewPhotosHint(int max) {
    return 'Add up to $max photos of what you received.';
  }

  @override
  String get reviewRemovePhoto => 'Remove photo';

  @override
  String get reviewPhotoUploading => 'Uploading photo…';

  @override
  String reviewPhotoLabel(int index, int count) {
    return 'Photo $index of $count';
  }

  @override
  String get invalidReviewPhoto => 'These photos can\'t be attached. Remove them and upload again.';

  @override
  String get pushCategoryWishlistDealsTitle => 'Wishlist deals';

  @override
  String get pushCategoryWishlistDealsBody =>
      'Price drops of 5% or more and flash sales on products in your wishlist.';

  @override
  String get reportContent => 'Report';

  @override
  String get reportReviewTitle => 'Report this review';

  @override
  String get reportQuestionTitle => 'Report this question';

  @override
  String get reportIntro =>
      'Tell us what\'s wrong. Our team checks every report; the content stays visible until they decide.';

  @override
  String get reportReasonSpam => 'Spam or advertising';

  @override
  String get reportReasonOffensive => 'Offensive or abusive';

  @override
  String get reportReasonOffTopic => 'Not about this product';

  @override
  String get reportReasonPersonalInfo => 'Personal information';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportNoteLabel => 'Details (optional)';

  @override
  String get reportNoteRequired => 'Describe the problem in at least 10 characters.';

  @override
  String get reportSubmit => 'Send report';

  @override
  String get reportSent => 'Thanks. Our team will review it.';

  @override
  String get reportOwnContent => 'You can\'t report your own review or question.';

  @override
  String get reportAlreadySent => 'You already reported this.';

  @override
  String get reportInvalid => 'Choose a reason and keep the details under 500 characters.';

  @override
  String get adminReportsTab => 'Reports';

  @override
  String get adminReportStatusOpen => 'Open';

  @override
  String get adminReportStatusDismissed => 'Dismissed';

  @override
  String get adminReportStatusActioned => 'Removed';

  @override
  String get noAdminReports => 'No reports here.';

  @override
  String get adminReportedReview => 'Review';

  @override
  String get adminReportedQuestion => 'Question';

  @override
  String adminReportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reports',
      one: '1 report',
    );
    return '$_temp0';
  }

  @override
  String get adminReportContentMissing => 'Already removed.';

  @override
  String get adminDismissReports => 'Dismiss';

  @override
  String get adminReportsDismissed => 'Reports dismissed; the content stays.';

  @override
  String get adminRemoveReviewTitle => 'Remove this review?';

  @override
  String get adminRemoveReviewMessage =>
      'It disappears from the product page and the rating is recalculated. The author is told the reason; the removal is audited.';

  @override
  String get adminRemoveReasonLabel => 'Reason told to the author';

  @override
  String get adminRemovePhoto => 'Remove photo';

  @override
  String get adminRemovePhotoTitle => 'Remove this photo?';

  @override
  String get adminRemovePhotoMessage =>
      'The review stays without this photo. The author is told the reason; the removal is audited.';

  @override
  String get adminReviewRemoved => 'Review removed.';

  @override
  String get adminReviewPhotoRemoved => 'Photo removed.';

  @override
  String get contentRemovedReviewTitle => 'Your review was removed';

  @override
  String get contentRemovedPhotoTitle => 'A photo was removed from your review';

  @override
  String get contentRemovedQuestionTitle => 'Your question was removed';

  @override
  String contentRemovedBody(String reason) {
    return 'Removed for: $reason. Tap to open the product.';
  }

  @override
  String adminReviewBy(String name) {
    return 'By $name';
  }

  @override
  String get navHomeTab => 'Home';

  @override
  String get navWishlistTab => 'Wishlist';

  @override
  String get navCartTab => 'Cart';

  @override
  String get navNotificationsTab => 'Alerts';

  @override
  String get navAccountTab => 'Account';

  @override
  String navUnreadNotifications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread notifications',
      one: '1 unread notification',
    );
    return '$_temp0';
  }

  @override
  String get accountShoppingSection => 'Shopping';

  @override
  String get followingEmptyTitle => 'No followed shops';

  @override
  String get followingEmptyMessage => 'Follow sellers to find their products and vouchers here.';

  @override
  String followingFollowerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count followers',
      one: '1 follower',
    );
    return '$_temp0';
  }

  @override
  String followingAlertsOn(String shop) {
    return 'Disable alerts from $shop';
  }

  @override
  String followingAlertsOff(String shop) {
    return 'Enable alerts from $shop';
  }

  @override
  String shopLogoLabel(String shop) {
    return '$shop logo';
  }

  @override
  String get chatsTitle => 'Chats';

  @override
  String get shopChatsTitle => 'Shop chats';

  @override
  String get orderChangeAddress => 'Change address';

  @override
  String get orderAddressChanged => 'The order goes to the new address.';

  @override
  String get orderAddressChangeClosed =>
      'The shop is already preparing this order, so its address can no longer be changed.';

  @override
  String get addressChangedNoticeTitle => 'Delivery address changed';

  @override
  String addressChangedNoticeBody(String order) {
    return 'The customer changed the address of order #$order. Check it before you pack.';
  }

  @override
  String get compareAdd => 'Compare';

  @override
  String compareOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return 'Compare $_temp0';
  }

  @override
  String compareFull(int max) {
    return 'You can compare $max products at a time. Take one out first.';
  }

  @override
  String get compareTitle => 'Compare products';

  @override
  String get compareClear => 'Take out all products';

  @override
  String compareRemove(String product) {
    return 'Take $product out of the comparison';
  }

  @override
  String get compareEmptyTitle => 'Nothing to compare yet';

  @override
  String get compareEmptyBody => 'Open a product and tap Compare to place it here.';

  @override
  String get compareNotLoaded => 'Could not be loaded';

  @override
  String get compareRating => 'Rating';

  @override
  String get compareNoRating => 'No ratings yet';

  @override
  String get compareStock => 'In stock';

  @override
  String get compareOptions => 'Options';

  @override
  String get compareShop => 'Shop';

  @override
  String get shipOrdersTitle => 'Ship many orders';

  @override
  String get shipOrdersHelp =>
      'Download the orders that wait for a parcel, fill in the carrier and tracking_number columns, save as CSV and choose the file. Lines you leave empty stay as they are. Keep tracking numbers as text, or a spreadsheet rounds long ones.';

  @override
  String get shipOrdersDownload => 'Download orders to ship';

  @override
  String get shipOrdersTypeHelp =>
      'Or type the numbers here: one carrier, and a tracking number for each order you ship now.';

  @override
  String shipOrdersCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check $count parcels',
      one: 'Check 1 parcel',
      zero: 'Enter carrier and numbers',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ship $count orders',
      one: 'Ship 1 order',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders ready, not shipped yet',
      one: '1 order ready, not shipped yet',
      zero: 'No order can be shipped',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders shipped',
      one: '1 order shipped',
      zero: 'No order was shipped',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders have a problem and stay as they are.',
      one: '1 order has a problem and stays as it is.',
    );
    return '$_temp0';
  }

  @override
  String get shipOrdersBack => 'Back to the list';

  @override
  String get shipOrdersNoneTitle => 'Nothing to ship';

  @override
  String get shipOrdersNoneBody => 'Paid orders that wait for a parcel appear here.';

  @override
  String get shipOrdersUnknown => 'Your shop has no order with this number';

  @override
  String get shipOrdersNotWaiting =>
      'This order does not wait for a parcel: it is unpaid, closed or already shipped';

  @override
  String get shipOrdersDuplicate => 'This order is in the list twice';

  @override
  String get shipOrdersRounded =>
      'The spreadsheet rounded this number. Format the column as text and enter it again';

  @override
  String shipOrdersRequired(String column) {
    return '$column is missing';
  }

  @override
  String shipOrdersTooLong(String column) {
    return '$column is longer than 100 characters';
  }

  @override
  String quantityDiscountOffer(int count, int percent, String price) {
    return 'Buy $count or more of the same option: $percent% off, $price each';
  }

  @override
  String quantityDiscountApplied(int percent) {
    return 'Quantity discount $percent%';
  }

  @override
  String get quantityDiscountAdd => 'Add quantity discount';

  @override
  String quantityDiscountAt(int count, int percent) {
    return 'Buy $count, save $percent%';
  }

  @override
  String get quantityDiscountTitle => 'Quantity discount';

  @override
  String quantityDiscountHelp(String product) {
    return 'Customers who buy enough of $product pay less for every unit. Each option counts on its own. A flash sale replaces the discount while it runs.';
  }

  @override
  String get quantityDiscountUnits => 'From how many units';

  @override
  String get quantityDiscountUnitsInvalid => 'Enter 2 to 100';

  @override
  String get quantityDiscountPercent => 'Percent off';

  @override
  String get quantityDiscountPercentInvalid => 'Enter 1 to 90';

  @override
  String get quantityDiscountOff => 'Remove';

  @override
  String get quantityDiscountSaved => 'Quantity discount updated';

  @override
  String get shopNewsTitle => 'Shop news';

  @override
  String get shopNewsHint => 'Tell your followers something new';

  @override
  String get shopNewsIntro =>
      'Your followers get a notification, and the message appears on your shop page. You can send 2 messages in 7 days.';

  @override
  String get shopNewsText => 'Message';

  @override
  String get shopNewsInvalid => 'Write 5 to 300 characters';

  @override
  String get shopNewsLimitError => 'You already sent 2 messages in the last 7 days.';

  @override
  String get shopNewsProduct => 'Product (optional)';

  @override
  String get shopNewsNoProduct => 'No product';

  @override
  String get shopNewsSend => 'Send to followers';

  @override
  String get shopNewsSent => 'Sent. Your followers get it in a moment.';

  @override
  String get shopNewsRemoveTitle => 'Remove this message?';

  @override
  String get shopNewsRemoveBody =>
      'It disappears from your shop page and from your followers\' notifications. It still counts towards the 2 messages in 7 days.';

  @override
  String get shopNewsRemoved => 'Message removed';

  @override
  String get shopNewsSection => 'News';

  @override
  String get shopNewsSwitchTitle => 'News from shops';

  @override
  String get shopNewsSwitchBody => 'Messages from the shops you follow, at most two a week each';

  @override
  String get reportShopNewsTitle => 'Report this message';

  @override
  String get contentRemovedNewsTitle => 'Your message to followers was removed';

  @override
  String get adminReportedShopNews => 'Shop news';

  @override
  String get adminRemoveShopNewsTitle => 'Remove this shop message?';

  @override
  String get adminRemoveShopNewsMessage =>
      'It disappears from the shop page and the followers\' notifications. The shop is told the reason, and the removal is recorded in the audit log.';

  @override
  String get adminShopNewsRemoved => 'Shop message removed';

  @override
  String shopNewsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can send $count more messages in these 7 days',
      one: 'You can send 1 more message in these 7 days',
      zero: 'You sent all messages for these 7 days',
    );
    return '$_temp0';
  }

  @override
  String shopNewsNoticeTitle(String shop) {
    return 'News from $shop';
  }

  @override
  String get chatWithShop => 'Chat with shop';

  @override
  String chatMessageShop(String shop) {
    return 'Message $shop';
  }

  @override
  String get chatMessageLabel => 'Message';

  @override
  String get chatMessageHint => 'Ask about stock, sizes or delivery';

  @override
  String get chatSend => 'Send';

  @override
  String get chatsEmptyTitle => 'No chats yet';

  @override
  String get chatsEmptyBody => 'Message a shop from any product page.';

  @override
  String get shopChatsEmptyBody => 'Messages from your customers appear here.';

  @override
  String get chatLoadEarlier => 'Load earlier messages';

  @override
  String get chatAboutProduct => 'About a product';

  @override
  String get chatThreadEmpty => 'Say hello to start the conversation.';

  @override
  String chatNotificationTitle(String name) {
    return 'New message from $name';
  }

  @override
  String chatUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String chatYouPrefix(String message) {
    return 'You: $message';
  }

  @override
  String get chatMenu => 'Chat options';

  @override
  String get chatBlock => 'Block chat';

  @override
  String get chatUnblock => 'Unblock';

  @override
  String get chatBlockConfirmTitle => 'Block this chat?';

  @override
  String get chatBlockConfirmBody =>
      'Neither of you can send messages until you unblock it. Earlier messages stay.';

  @override
  String get chatBlockedByYou => 'You blocked this chat. Unblock it to send messages.';

  @override
  String get chatBlockedByOther => 'This chat was blocked. You can\'t send messages here.';

  @override
  String get chatMessageRemoved => 'This message was removed by our team.';

  @override
  String get chatReportMessage => 'Report message';

  @override
  String get reportChatMessageTitle => 'Report this message';

  @override
  String get contentRemovedChatTitle => 'A chat message of yours was removed';

  @override
  String get adminReportedChatMessage => 'Chat message';

  @override
  String get adminReportPrivateChat => 'private chat';

  @override
  String get adminRemoveChatMessageTitle => 'Remove this chat message?';

  @override
  String get adminRemoveChatMessageMessage =>
      'It shows as removed in the private chat. The author is told the reason; the removal is recorded in the audit log.';

  @override
  String get adminChatMessageRemoved => 'Chat message removed.';

  @override
  String contentRemovedChatBody(String reason) {
    return 'Removed for: $reason. Tap to open the chat.';
  }

  @override
  String cartSelectShop(String shop) {
    return 'Select everything from $shop';
  }

  @override
  String cartSelectItem(String name) {
    return 'Select $name for checkout';
  }

  @override
  String get cartSelectAll => 'Select all items for checkout';

  @override
  String searchShowingResultsFor(String query) {
    return 'No results as typed. Showing results for \"$query\".';
  }

  @override
  String get searchNoResultsTitle => 'No matching products';

  @override
  String searchNoResultsBody(String query) {
    return 'Nothing matches \"$query\". Try fewer or different words.';
  }

  @override
  String get returnsTitle => 'Returns';

  @override
  String get shopReturnsTitle => 'Shop returns';

  @override
  String get returnOrExchange => 'Return or exchange';

  @override
  String get returnRequestTitle => 'Return or exchange this order';

  @override
  String get returnWholeOrderHint =>
      'Choose what to return; everything is chosen at first. The shop reviews your request first.';

  @override
  String get returnKindRefund => 'Refund';

  @override
  String get returnKindExchange => 'Exchange';

  @override
  String get returnReasonLabel => 'Reason';

  @override
  String get returnReasonDamaged => 'Arrived damaged';

  @override
  String get returnReasonWrongItem => 'Wrong item';

  @override
  String get returnReasonNotAsDescribed => 'Not as described';

  @override
  String get returnReasonChangedMind => 'Changed my mind';

  @override
  String get returnReasonOther => 'Something else';

  @override
  String get returnNoteLabel => 'Details (optional)';

  @override
  String get returnNoteRequired => 'Describe the problem in at least 10 characters.';

  @override
  String get returnSubmit => 'Send request';

  @override
  String get returnStatusRequested => 'Waiting for the shop';

  @override
  String get returnStatusApproved => 'Approved: send it back';

  @override
  String get returnStatusRejected => 'Declined';

  @override
  String get returnStatusCancelled => 'Cancelled';

  @override
  String get returnStatusShippedBack => 'On its way back';

  @override
  String get returnStatusReceived => 'Received by the shop';

  @override
  String get returnStatusRefundRequested => 'Refund under review';

  @override
  String get returnStatusReplacementShipped => 'Replacement shipped';

  @override
  String get returnAddPhoto => 'Add a photo';

  @override
  String get returnCancel => 'Cancel request';

  @override
  String get returnAddTracking => 'Add return tracking';

  @override
  String get returnCarrierLabel => 'Carrier';

  @override
  String get returnTrackingLabel => 'Tracking number';

  @override
  String get returnTrackingRequired => 'Enter the carrier and tracking number.';

  @override
  String get returnApprove => 'Approve';

  @override
  String get returnReject => 'Decline';

  @override
  String get returnApproveNoteLabel => 'Return instructions (address, notes)';

  @override
  String get returnRejectNoteLabel => 'Why you decline (the customer sees this)';

  @override
  String get returnRejectNoteRequired => 'Give a reason of at least 10 characters.';

  @override
  String get returnMarkReceived => 'Mark received';

  @override
  String get returnShipReplacement => 'Add replacement tracking';

  @override
  String get returnRestock => 'Put back in stock';

  @override
  String get returnChooseItems => 'Choose at least one item to return.';

  @override
  String get returnFewer => 'One fewer';

  @override
  String get returnMore => 'One more';

  @override
  String returnUnitsOf(int count, int total) {
    return '$count of $total';
  }

  @override
  String returnPartOfOrder(String items) {
    return 'Part of the order: $items';
  }

  @override
  String returnRefundAmount(String amount) {
    return 'Refund $amount';
  }

  @override
  String orderPartlyRefunded(String amount) {
    return 'Partly refunded: $amount';
  }

  @override
  String get sellerInfoUnavailable => 'Seller information is unavailable';

  @override
  String get productVariantsTitle => 'Product variants';

  @override
  String get returnRestockTitle => 'Put the items back in stock?';

  @override
  String get returnRestockMessage =>
      'Every item of this order goes back into your stock and the inventory ledger. This cannot be undone.';

  @override
  String get returnRestockedNote => 'Back in stock';

  @override
  String get returnsEmptyTitle => 'No returns';

  @override
  String get returnsEmptyBody =>
      'Delivered orders can be returned or exchanged within 14 days from the order page.';

  @override
  String get shopReturnsEmptyBody => 'Return requests from customers appear here.';

  @override
  String get returnShowWaiting => 'Waiting';

  @override
  String get returnShowAll => 'All';

  @override
  String get returnRequestedMessage =>
      'Return requested. You can add photos of what is wrong until the shop decides.';

  @override
  String get returnUpdatedMessage => 'Return updated.';

  @override
  String get returnNoticeRequested => 'New return request';

  @override
  String get returnNoticeApproved => 'Your return was approved';

  @override
  String get returnNoticeRejected => 'Your return was declined';

  @override
  String get returnNoticeShippedBack => 'A return is on its way back';

  @override
  String get returnNoticeReceived => 'Your return arrived';

  @override
  String get returnNoticeReplacementShipped => 'Your replacement is on its way';

  @override
  String returnShopNote(String note) {
    return 'Shop: $note';
  }

  @override
  String returnFromCustomer(String name) {
    return 'From $name';
  }

  @override
  String returnOrderShort(String id) {
    return 'Order #$id';
  }

  @override
  String get returnSaveParcel => 'Save';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

  @override
  String get mallBadge => 'Mall';

  @override
  String get checkoutVariantUnavailable => 'The selected product option is no longer available.';

  @override
  String get shopCouponCodeHint => 'e.g. SHOP10';

  @override
  String get platformCouponCodeHint => 'e.g. SAVE10';

  @override
  String checkoutVoucherSaving(String code, String amount) {
    return '$code • Save ฿$amount';
  }

  @override
  String get checkoutRemoveVouchers => 'Remove vouchers';

  @override
  String refundOrderTitle(String id) {
    return 'Order $id';
  }

  @override
  String get supportSubjectLabel => 'Subject';

  @override
  String get supportCategoryLabel => 'Category';

  @override
  String supportReplyTitle(String subject) {
    return 'Reply: $subject';
  }

  @override
  String get refundReviewNote => 'Refunds are reviewed before provider processing.';

  @override
  String get shareProduct => 'Share product';

  @override
  String get sellerSummaryError => 'Open the shop directly or retry this summary.';

  @override
  String get sellerProfileLoading => 'Loading seller profile...';

  @override
  String get shopInitialFallback => 'S';

  @override
  String shopBannerLabel(String shop) {
    return '$shop banner';
  }

  @override
  String shopFollowersProducts(String followers, String products) {
    return '$followers followers  •  $products products';
  }

  @override
  String followerRewardCode(String code) {
    return 'Follower reward: $code';
  }

  @override
  String get followShop => 'Follow';

  @override
  String get followingShop => 'Following';

  @override
  String get languageEnglishNative => 'English';

  @override
  String get languageThaiNative => 'ไทย';

  @override
  String get sellerVoucherAudience => 'Voucher audience';

  @override
  String get sellerFirstFollowerReward => 'First-time follower reward';

  @override
  String get variantsHelp => 'Use separate SKU, size/color, price, and stock.';

  @override
  String variantNumber(int number) {
    return 'Variant $number';
  }

  @override
  String get removeVariant => 'Remove variant';

  @override
  String get skuLabel => 'SKU';

  @override
  String get optionNameLabel => 'Option name';

  @override
  String get sizeOptionalLabel => 'Size (optional)';

  @override
  String get colorOptionalLabel => 'Color (optional)';

  @override
  String get shopProfileIntro =>
      'Keep the public information customers use to trust your shop accurate and easy to understand.';

  @override
  String get shopDescriptionLabel => 'Shop description';

  @override
  String get shopLocationLabel => 'Shop location';

  @override
  String get logoUrlLabel => 'Logo HTTPS URL';

  @override
  String get bannerUrlLabel => 'Banner HTTPS URL';

  @override
  String get shippingPolicyLabel => 'Shipping policy';

  @override
  String get returnPolicyLabel => 'Return policy';

  @override
  String get shareSeller => 'Share seller';

  @override
  String get shopBestsellers => 'Bestsellers';

  @override
  String get shopNewArrivals => 'New arrivals';

  @override
  String get shopNoMatchTitle => 'No matching products';

  @override
  String get shopNoMatchMessage => 'Try another search, category, or sort.';

  @override
  String get shopAllProducts => 'All products';

  @override
  String shopItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get shopSearchHint => 'Search this shop';

  @override
  String get shopAlertsDisable => 'Disable shop alerts';

  @override
  String get shopAlertsEnable => 'Enable shop alerts';

  @override
  String get shopStatRating => 'Rating';

  @override
  String get shopStatSold => 'Sold';

  @override
  String get shopStatResponse => 'Response';

  @override
  String get shopStatOnTimeShip => 'On-time ship';

  @override
  String get shopStatAvgShip => 'Avg ship';

  @override
  String get shopStatFollowers => 'Followers';

  @override
  String pageOfTotal(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get noAdminReturns => 'No returns here.';

  @override
  String get adminReturnsOpen => 'Open';

  @override
  String get adminReturnsClosed => 'Closed';

  @override
  String adminReturnParties(String customer, String shop) {
    return '$customer → $shop';
  }

  @override
  String get unitsReturned => 'Units returned';

  @override
  String get returnsByProduct => 'Returns by product';

  @override
  String returnedOfSold(int returned, int sold, String rate) {
    return '$returned of $sold returned · $rate';
  }

  @override
  String returnedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count returned',
      one: '1 returned',
    );
    return '$_temp0';
  }

  @override
  String returnReasonUnits(String reason, int units) {
    return '$reason: $units';
  }

  @override
  String get noReturnsInPeriod => 'No returns from orders in this period.';

  @override
  String get signOutSessionExpired => 'Your session expired. Please sign in again.';

  @override
  String get signOutSessionNotRestored =>
      'We could not restore your session. Please sign in again.';

  @override
  String get productImportTitle => 'Add products from a file';

  @override
  String get productImportHelp =>
      'Fill in the template in Excel or Google Sheets, one product per line, and save it as CSV. You see everything before it is added. Photos and options are added to each product afterwards.';

  @override
  String get productImportGetTemplate => 'Get the template';

  @override
  String get productImportChooseFile => 'Choose a file';

  @override
  String get productImportTemplate =>
      'name,description,category,price,stock\nCanvas tote bag,Strong cotton with an inside pocket,Fashion,290,25\nDesk lamp,\"Warm light, three levels\",Electronics,\"1,290.50\",10\n';

  @override
  String productImportReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products can be added',
      one: '1 product can be added',
      zero: 'No product can be added yet',
    );
    return '$_temp0';
  }

  @override
  String productImportAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products added',
      one: '1 product added',
      zero: 'No product was added',
    );
    return '$_temp0';
  }

  @override
  String productImportAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count products',
      one: 'Add 1 product',
    );
    return '$_temp0';
  }

  @override
  String productImportRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lines need a fix and are left out. Fix them in your file and choose the file again.',
      one: '1 line needs a fix and is left out. Fix it in your file and choose the file again.',
    );
    return '$_temp0';
  }

  @override
  String productImportRow(int row) {
    return 'Line $row';
  }

  @override
  String productImportColumn(String column) {
    String _temp0 = intl.Intl.selectLogic(column, {
      'name': 'name',
      'description': 'description',
      'category': 'category',
      'price': 'price',
      'stock': 'stock',
      'other': '$column',
    });
    return '$_temp0';
  }

  @override
  String productImportRequired(String column) {
    return 'The $column is missing';
  }

  @override
  String productImportTooLong(String column) {
    return 'The $column is too long';
  }

  @override
  String productImportOther(String column) {
    return 'The $column was not accepted';
  }

  @override
  String get productImportUnknownCategory =>
      'This is not one of the shop\'s categories; the product form lists them';

  @override
  String get productImportInvalidPrice =>
      'Write the price as a number from 1 to 1,000,000, like 1290.50';

  @override
  String get productImportInvalidStock => 'Write the stock as a whole number from 0 to 1,000,000';

  @override
  String get productImportDuplicate => 'This name is already on an earlier line';

  @override
  String get productImportAlreadyInShop => 'Your shop already has a product with this name';

  @override
  String get productImportUnreadable => 'This file cannot be read. Save it as CSV and try again.';

  @override
  String get productImportEmpty => 'The file has no products.';

  @override
  String get productImportColumns =>
      'The first line must have the column titles of the file you downloaded.';

  @override
  String get productImportTooManyRows => 'The file is too large. Split it into smaller files.';

  @override
  String get recommendedForYou => 'Recommended for you';

  @override
  String get boughtTogether => 'Often bought together';

  @override
  String get similarProducts => 'Similar products';

  @override
  String get parcelPickedUp => 'Picked up by the carrier';

  @override
  String get parcelInTransit => 'On the way';

  @override
  String get parcelOutForDelivery => 'Out for delivery';

  @override
  String get parcelFollowedAutomatically =>
      'Followed automatically: the order becomes delivered by itself.';

  @override
  String get sellerReviewsTab => 'Reviews';

  @override
  String get sellerReviewsUnreplied => 'Waiting for a reply';

  @override
  String get sellerReviewsAll => 'All';

  @override
  String get noUnrepliedReviews => 'Every review has a reply.';

  @override
  String get noSellerReviews => 'Reviews of your products appear here.';

  @override
  String get replyToReview => 'Reply';

  @override
  String get editReply => 'Edit reply';

  @override
  String get removeReply => 'Remove reply';

  @override
  String get replyFieldLabel => 'Your public reply';

  @override
  String get replySaved => 'Reply saved. Everyone can see it.';

  @override
  String get replyRemoved => 'Reply removed.';

  @override
  String get shopReplyLabel => 'Reply from the shop';

  @override
  String get adminRemoveReplyTitle => 'Remove the shop\'s reply?';

  @override
  String get adminRemoveReplyMessage =>
      'The review stays without the reply. The shop is told the reason; the removal is audited.';

  @override
  String get adminReviewReplyRemoved => 'The reply was removed and the shop notified.';

  @override
  String get contentRemovedReplyTitle => 'Your reply to a review was removed';

  @override
  String get buyAgain => 'Buy again';

  @override
  String get buyAgainNothingTitle => 'Nothing from this order can be bought now';

  @override
  String get buyAgainSomeTitle => 'Some products could not be added';

  @override
  String get buyAgainSoldOut => 'Sold out.';

  @override
  String get buyAgainUnavailable => 'No longer for sale.';

  @override
  String buyAgainFewerLeft(int added, int requested) {
    return 'Only $added of $requested added: no more in stock.';
  }

  @override
  String get buyAgainOpenCart => 'Open cart';

  @override
  String get close => 'Close';

  @override
  String shopOnHolidayUntil(String date) {
    return 'This shop is on holiday and takes orders again on $date.';
  }

  @override
  String namedShopOnHolidayUntil(String shop, String date) {
    return '$shop is on holiday and takes orders again on $date.';
  }

  @override
  String get shopHolidayCheckoutHelp => 'Go back and leave out its products to order the rest now.';

  @override
  String get shopOnHolidayError =>
      'A shop in this order is on holiday and takes no orders until it is back.';

  @override
  String get shopHolidayTitle => 'Holiday';

  @override
  String get shopHolidayHelp =>
      'Your shop and products stay visible, but nobody can order until you are back. Orders you already have still need to be sent.';

  @override
  String get shopHolidayStart => 'Close for a holiday';

  @override
  String get shopHolidayEnd => 'Open the shop now';

  @override
  String get shopHolidayReturnDate => 'First day you take orders again';

  @override
  String get shopHolidayMessageTitle => 'Message for customers';

  @override
  String get shopHolidayMessageLabel => 'Message (optional)';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get clearRecentSearches => 'Clear recent searches';

  @override
  String get searchKindCategory => 'Category';

  @override
  String get searchKindShop => 'Shop';

  @override
  String get productFilesMenu => 'Product files';

  @override
  String get productUpdateTitle => 'Change prices and stock from a file';

  @override
  String get productUpdateHelp =>
      'Download your products, change the price and stock columns in Excel or Google Sheets, and save as CSV. Leave the other columns as they are. You see every change before it is saved.';

  @override
  String get productUpdateDownload => 'Download my products';

  @override
  String get productUpdateChooseFile => 'Choose the edited file';

  @override
  String productUpdateReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes, not saved yet',
      one: '1 change, not saved yet',
      zero: 'Nothing to change',
    );
    return '$_temp0';
  }

  @override
  String productUpdateSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes saved',
      one: '1 change saved',
      zero: 'Nothing was changed',
    );
    return '$_temp0';
  }

  @override
  String productUpdateSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count changes',
      one: 'Save 1 change',
    );
    return '$_temp0';
  }

  @override
  String productUpdatePriceChange(String from, String to) {
    return 'Price $from → $to';
  }

  @override
  String productUpdateStockChange(int from, int to) {
    return 'Stock $from → $to';
  }

  @override
  String get productUpdateUnknownProduct =>
      'Your shop has no such product. Do not change the ID columns.';

  @override
  String productUpdateStockMoved(String stock) {
    return 'The stock is $stock now: something was sold or restocked since the download';
  }

  @override
  String get orderEmailsTitle => 'Order emails';

  @override
  String get orderEmailsBody =>
      'An email when your order is paid, shipped, delivered or refunded. Sent once your email address is verified.';

  @override
  String get reviewHelpful => 'Helpful';

  @override
  String reviewHelpfulCount(int count) {
    return 'Helpful ($count)';
  }

  @override
  String get reviewOrderNewest => 'Newest';

  @override
  String get reviewOrderHelpful => 'Most helpful';

  @override
  String get reviewOwnVote => 'You cannot vote on your own review or on reviews of your products.';

  @override
  String joinedFacts(String first, String second) {
    return '$first · $second';
  }

  @override
  String adminRemovePhotoNumber(int number) {
    return 'Remove photo $number';
  }

  @override
  String adminReportReasons(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reports',
      one: '1 report',
    );
    return '$_temp0: $reasons';
  }

  @override
  String checkoutCount(int count) {
    return 'Checkout ($count)';
  }

  @override
  String nextStatusCheckAt(String time) {
    return 'Next status check: $time';
  }

  @override
  String orderShipToName(String name) {
    return 'Ship to: $name';
  }

  @override
  String flashSalePercentOff(int percent) {
    return 'Flash sale -$percent%';
  }

  @override
  String couponUses(int used, String limit) {
    return '$used/$limit used';
  }

  @override
  String couponEnds(String date) {
    return 'Ends $date';
  }

  @override
  String percentOff(int percent) {
    return '$percent% off';
  }

  @override
  String get ratingFourUp => '4 stars and up';

  @override
  String amountOff(String amount) {
    return '$amount off';
  }

  @override
  String get saveForLater => 'Save for later';

  @override
  String savedForLater(int count) {
    return 'Saved for later ($count)';
  }

  @override
  String savedQuantity(int count) {
    return 'Quantity $count';
  }

  @override
  String get moveToCart => 'Move to cart';

  @override
  String removeSaved(String name) {
    return 'Remove $name from saved items';
  }

  @override
  String get savedItemsFull => 'You can save up to 50 products for later. Remove one first.';

  @override
  String get stockForecastTitle => 'How long stock lasts';

  @override
  String get stockForecastHelp =>
      'At the pace of the last 30 days, soonest first. Products that did not sell are not listed.';

  @override
  String stockForecastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'About $days days left',
      one: 'About 1 day left',
      zero: 'Gone within a day',
    );
    return '$_temp0';
  }

  @override
  String stockForecastPace(int stock, int units, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$stock in stock · $units sold in $_temp0';
  }

  @override
  String get stockForecastEmpty => 'Nothing to forecast yet';

  @override
  String get stockForecastEmptyMessage => 'Products appear here once they sell.';

  @override
  String get stockAlertAdd => 'Set a low-stock alert';

  @override
  String stockAlertAt(int count) {
    return 'Alert at $count or fewer';
  }

  @override
  String get stockAlertTitle => 'Low-stock alert';

  @override
  String stockAlertHelp(String product) {
    return 'You get one notification when $product runs low. Each size or colour counts on its own.';
  }

  @override
  String get stockAlertLimit => 'Units left';

  @override
  String get stockAlertInvalid => 'Enter a number from 1 to 9999.';

  @override
  String get stockAlertOff => 'Turn off';

  @override
  String get stockAlertSave => 'Save';

  @override
  String get stockAlertSaved => 'Low-stock alert saved.';

  @override
  String get lowStockNoticeTitle => 'Low stock';

  @override
  String lowStockNoticeBody(String product, String left) {
    return '$product: $left left.';
  }

  @override
  String get quickRepliesTitle => 'Quick replies';

  @override
  String get quickRepliesHelp => 'Tap one to put it into your message.';

  @override
  String get quickRepliesEmpty =>
      'Save short answers you send often, then add them to a message with one tap.';

  @override
  String get quickReplyAdd => 'Add a quick reply';

  @override
  String get quickReplyEdit => 'Edit';

  @override
  String get quickReplyMenu => 'Edit or delete';

  @override
  String get quickReplyLabel => 'Reply';

  @override
  String get quickReplyHint => 'Yes, it is in stock.';

  @override
  String get quickReplyEmpty => 'Write the reply first.';

  @override
  String get downloadOrders => 'Download orders';

  @override
  String get downloadOrdersDays => 'Orders placed on these days';

  @override
  String get downloadOrdersSave => 'Download';

  @override
  String get downloadOrdersFewerDays =>
      'Choose fewer days: at most one year and 5,000 orders per file.';

  @override
  String get packingSlip => 'Packing slip';

  @override
  String get packingSlipUnavailable =>
      'A packing slip is available for paid orders that were not cancelled or refunded.';

  @override
  String get devicesTitle => 'Signed-in devices';

  @override
  String get devicesHelp =>
      'Your account is signed in here. If you do not know a device, sign it out and change your password.';

  @override
  String get deviceUnknown => 'Unknown device';

  @override
  String get deviceThisOne => 'This device';

  @override
  String deviceLastUsed(String time) {
    return 'Last used $time';
  }

  @override
  String deviceSignedIn(String time) {
    return 'Signed in $time';
  }

  @override
  String get devicesSignOut => 'Sign out';

  @override
  String devicesSignOutOne(String name) {
    return 'Sign out $name?';
  }

  @override
  String get devicesSignOutBody =>
      'It must sign in again with your password and gets no more notifications.';

  @override
  String get devicesSignOutOthers => 'Sign out all other devices';

  @override
  String get devicesSignOutOthersConfirm => 'Sign out all other devices?';

  @override
  String get devicesSignedOut => 'Signed out.';

  @override
  String reviewFilterStars(int stars, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String reviewFilterPhotos(int count) {
    return 'With photos ($count)';
  }

  @override
  String get reviewFilterEmpty => 'No reviews match this choice.';

  @override
  String get reviewFilterClear => 'Show all reviews';

  @override
  String get ordersSearchHint => 'Product, shop or order number';

  @override
  String get shopOrdersSearchHint => 'Product, customer, order or parcel number';

  @override
  String get orderGroupAll => 'All';

  @override
  String get orderGroupToPay => 'To pay';

  @override
  String get orderGroupToShip => 'To ship';

  @override
  String get ordersNoMatch => 'No orders match';

  @override
  String get ordersNoMatchMessage => 'Try another word or status.';

  @override
  String get ordersShowAll => 'Show all orders';

  @override
  String get newSignInTitle => 'New sign-in to your account';

  @override
  String newSignInBody(String device) {
    return 'Signed in on $device. If this was not you, change your password and sign that device out.';
  }

  @override
  String get newSignInBodyUnknown =>
      'Signed in on an unknown device. If this was not you, change your password and sign that device out.';

  @override
  String get shopStatUnrated => 'New';

  @override
  String get hideProduct => 'Hide from shop';

  @override
  String get showProduct => 'Show in shop';

  @override
  String get productHiddenLabel => 'Hidden from shoppers';

  @override
  String productHiddenDone(String name) {
    return '$name is hidden. Its reviews and sales history stay.';
  }

  @override
  String productShownDone(String name) {
    return '$name is back in your shop.';
  }

  @override
  String get chatSendPhoto => 'Send a photo';

  @override
  String get chatSendPhotoTitle => 'Send this photo?';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatPhotoSent => 'Sent a photo';

  @override
  String get offlineNotice =>
      'No connection. You see what was loaded before; buying works again once you are connected.';

  @override
  String get offlineCheck => 'Check again';

  @override
  String get staffTitle => 'Shop staff';

  @override
  String get staffPeopleTab => 'People';

  @override
  String get staffActivityTab => 'Activity';

  @override
  String get staffIntro =>
      'Staff help run the shop with their own account. You decide what each of them can do.';

  @override
  String get staffInvite => 'Invite staff';

  @override
  String get staffSendInvitation => 'Send invitation';

  @override
  String get staffInviteHint =>
      'Enter the email address of the person\'s account. They accept the invitation in the app, on their Account page, once that address is confirmed.';

  @override
  String get staffPermissionProducts => 'Products and stock';

  @override
  String get staffPermissionOrders => 'Orders and returns';

  @override
  String get staffPermissionCustomers => 'Chats, questions and reviews';

  @override
  String get staffOwnerOnly =>
      'Payouts, sales figures, coupons, flash sales, the shop page and staff stay with you.';

  @override
  String get staffWaiting => 'Invitation not accepted yet';

  @override
  String get staffInvited => 'Invitation sent';

  @override
  String get staffSaved => 'Permissions saved';

  @override
  String get staffRemoved => 'Removed from the shop';

  @override
  String get staffRemoveTitle => 'Remove from the shop?';

  @override
  String staffRemoveBody(String email) {
    return '$email loses access to the shop at once.';
  }

  @override
  String get staffActivityEmpty => 'No activity yet';

  @override
  String get staffActivityHint => 'What staff do for the shop shows here for 90 days.';

  @override
  String staffAction(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'product_created': 'Added a product',
      'product_updated': 'Changed a product',
      'product_deleted': 'Deleted a product',
      'quantity_discount_changed': 'Changed a quantity discount',
      'product_copied': 'Copied a product',
      'product_hidden': 'Hid a product',
      'product_shown': 'Showed a hidden product',
      'products_imported': 'Added products from a file',
      'products_downloaded': 'Downloaded the product file',
      'products_file_updated': 'Changed products with a file',
      'products_changed': 'Changed several products',
      'stock_alert_changed': 'Changed a low-stock alert',
      'orders_downloaded': 'Downloaded orders',
      'orders_shipped': 'Shipped several orders',
      'packing_slip_downloaded': 'Downloaded a packing slip',
      'order_updated': 'Updated an order',
      'return_approved': 'Approved a return',
      'return_rejected': 'Declined a return',
      'return_received': 'Received a return',
      'replacement_sent': 'Sent a replacement',
      'return_restocked': 'Put a return back into stock',
      'shop_sections_changed': 'Changed the shop page sections',
      'auto_reply_changed': 'Changed the automatic chat answer',
      'quick_replies_changed': 'Changed the quick replies',
      'question_answered': 'Answered a question',
      'review_replied': 'Replied to a review',
      'review_reply_removed': 'Removed a reply to a review',
      'message_sent': 'Sent a chat message',
      'chat_blocked': 'Blocked a chat',
      'chat_unblocked': 'Unblocked a chat',
      'other': '$action',
    });
    return '$_temp0';
  }

  @override
  String get shopWorkTitle => 'Work for a shop';

  @override
  String shopWorkAt(String shop) {
    return 'You work for $shop';
  }

  @override
  String shopWorkInvitation(String shop) {
    return '$shop invites you to help run the shop';
  }

  @override
  String shopWorkMay(String permissions) {
    return 'You can work on: $permissions';
  }

  @override
  String get shopWorkLogged =>
      'The owner can see what you do for the shop, with your name and email address.';

  @override
  String get shopWorkLeave => 'Stop working for this shop';

  @override
  String get shopWorkAccept => 'Accept';

  @override
  String get shopWorkDecline => 'Decline';

  @override
  String get shopWorkEmpty => 'No shop';

  @override
  String get shopWorkEmptyHint =>
      'Invitations from shops show here once your email address is confirmed.';

  @override
  String get staffExistsError => 'This person is already invited or works for the shop';

  @override
  String get staffLimitError => 'A shop can have at most 20 staff, invitations included';

  @override
  String get invalidStaffError =>
      'Enter another person\'s email address and choose what they can do';

  @override
  String get staffNotAllowedError =>
      'Sellers and people who already work for a shop cannot join another one';

  @override
  String get staffPermissionError => 'The shop\'s owner has not allowed this';

  @override
  String get staffSave => 'Save';

  @override
  String get checkoutNoteTitle => 'Note to the shop (optional)';

  @override
  String get checkoutNoteHint => 'For example: leave it at the front desk';

  @override
  String get orderCustomerNote => 'Note to the shop';

  @override
  String get invalidOrderNoteError => 'A note to the shop has at most 300 characters.';

  @override
  String get reviewRemindersTitle => 'Review reminders';

  @override
  String get reviewRemindersBody => 'One reminder per order, three days after delivery.';

  @override
  String get reviewReminderNoticeTitle => 'Rate your purchase';

  @override
  String reviewReminderNoticeBody(String product) {
    return 'How do you like $product? Your review helps other shoppers.';
  }

  @override
  String reviewReminderNoticeBodyMore(String product, int count) {
    return 'How do you like $product and $count more? Your review helps other shoppers.';
  }

  @override
  String get cartRemindersTitle => 'Cart reminders';

  @override
  String get cartRemindersBody => 'One reminder when you leave your cart for three days.';

  @override
  String get cartReminderNoticeTitle => 'Still thinking it over?';

  @override
  String cartReminderNoticeBody(String product) {
    return '$product is still in your cart.';
  }

  @override
  String cartReminderNoticeBodyMore(String product, int count) {
    return '$product and $count more are still in your cart.';
  }

  @override
  String get changeEmailTitle => 'Change email';

  @override
  String changeEmailIntro(String email) {
    return 'You sign in with $email. We send a 6-digit code to the new address; the account changes only once you enter it.';
  }

  @override
  String get changeEmailNewLabel => 'New email';

  @override
  String get changeEmailUnchanged => 'Your account uses this email already';

  @override
  String get changeEmailTaken => 'Another account uses this email';

  @override
  String changeEmailCodeSent(String email) {
    return 'A code is on its way to $email. It expires in 10 minutes.';
  }

  @override
  String get changeEmailTooSoon => 'Too many tries. Wait a minute and try again.';

  @override
  String changeEmailDone(String email) {
    return 'You sign in with $email from now on.';
  }

  @override
  String get emailChangedNoticeTitle => 'Your email address was changed';

  @override
  String emailChangedNoticeBody(String email) {
    return 'You sign in with $email now. If this was not you, change your password and contact support.';
  }

  @override
  String get variantPhoto => 'Photo of this option (optional)';

  @override
  String get variantPhotoAddFirst =>
      'Add product photos below, then choose the one that shows this option.';

  @override
  String variantPhotoNumber(int number) {
    return 'Photo $number';
  }

  @override
  String get productStartTitle => 'Goes on sale';

  @override
  String get productStartNow => 'Right away';

  @override
  String get productStartLater => 'At a set time';

  @override
  String get productStartHelp =>
      'Shoppers cannot see it before then. Your followers hear about it at that moment.';

  @override
  String get productStartPassed => 'Choose a time that has not passed yet.';

  @override
  String get productPlanStart => 'Plan a start';

  @override
  String get productChangeStart => 'Change the start';

  @override
  String productPlannedLabel(String time) {
    return 'On sale from $time';
  }

  @override
  String productPlannedDone(String name, String time) {
    return '$name goes on sale $time.';
  }

  @override
  String get voucherWalletTitle => 'My vouchers';

  @override
  String get voucherWalletEmpty => 'No vouchers saved';

  @override
  String get voucherWalletEmptyBody => 'Save vouchers on a shop\'s page to use them at checkout.';

  @override
  String get voucherSave => 'Save voucher';

  @override
  String get voucherRemove => 'Remove from my vouchers';

  @override
  String get voucherSaved => 'Voucher saved';

  @override
  String get voucherRemoved => 'Voucher removed';

  @override
  String voucherEnds(String time) {
    return 'Until $time';
  }

  @override
  String voucherEndsSoon(String time) {
    return 'Ends soon: $time';
  }

  @override
  String get voucherUpcoming => 'Cannot be used yet';

  @override
  String get voucherUsed => 'Used';

  @override
  String get voucherGone => 'No longer available';

  @override
  String get voucherExpired => 'Expired';

  @override
  String voucherMinSpend(String amount) {
    return 'Spend at least $amount';
  }

  @override
  String get voucherFollowReward => 'For following the shop';

  @override
  String get voucherWalletFull => 'You can save up to 50 vouchers. Remove one first.';

  @override
  String voucherSuggestion(String amount, String shop) {
    return 'Save $amount with your voucher from $shop';
  }

  @override
  String get voucherUse => 'Use voucher';

  @override
  String get cancelReasonQuestion => 'Why are you cancelling? (optional)';

  @override
  String get cancelReasonChangedMind => 'Changed my mind';

  @override
  String get cancelReasonWrongItem => 'Picked the wrong item';

  @override
  String get cancelReasonWrongAddress => 'Wrong address';

  @override
  String get cancelReasonFoundCheaper => 'Found it cheaper';

  @override
  String get cancelReasonShippingCost => 'Delivery costs too much';

  @override
  String get cancelReasonPaymentProblem => 'Could not pay';

  @override
  String get cancelReasonOther => 'Something else';

  @override
  String get cancelReasonExpired => 'Not paid in time';

  @override
  String get cancelReasonPaymentFailed => 'Payment refused';

  @override
  String get cancelReasonNotGiven => 'No reason given';

  @override
  String get cancelReasonsTitle => 'Why orders were cancelled';

  @override
  String get noCancelledOrdersInPeriod => 'No orders were cancelled in this period.';

  @override
  String get reviewsShowMore => 'Show more reviews';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
    );
    return '$_temp0';
  }

  @override
  String get copyProduct => 'Copy product';

  @override
  String copyProductName(String name) {
    return '$name (copy)';
  }

  @override
  String get copyProductDone => 'Copied. The new product is hidden and has no stock yet.';

  @override
  String get daysOffTitle => 'Days off';

  @override
  String get daysOffHelp =>
      'You pack nothing on these days, so delivery dates skip them. Customers can still order.';

  @override
  String get daysOffAddDate => 'Add a date';

  @override
  String get daysOffRemoveDate => 'Remove this date';

  @override
  String daysOffShown(String days) {
    return 'Does not pack on: $days';
  }

  @override
  String get chatAutoReplyTitle => 'Automatic answer';

  @override
  String get chatAutoReplyHelp =>
      'Sent when a customer writes outside your hours, on your days off or during a shop holiday, at most once in 12 hours per chat. Their message stays unread for you.';

  @override
  String get chatAutoReplySwitch => 'Answer automatically';

  @override
  String get chatAutoReplyText => 'Your answer';

  @override
  String get chatAutoReplyHint => 'We are closed now and will answer tomorrow.';

  @override
  String chatAutoReplyOpens(String time) {
    return 'Opens $time';
  }

  @override
  String chatAutoReplyCloses(String time) {
    return 'Closes $time';
  }

  @override
  String get chatAutoReplyEmpty => 'Write the answer first.';

  @override
  String get chatAutoReplyHoursInvalid => 'The closing time must be later than the opening time.';

  @override
  String get chatAutomatic => 'Automatic answer';

  @override
  String get chatAutoReplySave => 'Save';

  @override
  String get specifications => 'Specifications';

  @override
  String get specificationsHelp =>
      'Facts customers look for. Products can be compared by them, so use the same names for similar products.';

  @override
  String get specificationSuggestions => 'Material,Weight,Dimensions,Made in';

  @override
  String get specificationName => 'Name';

  @override
  String get specificationValue => 'Value';

  @override
  String get specificationAdd => 'Other';

  @override
  String get specificationRemove => 'Remove specification';

  @override
  String get specificationNameMissing => 'Enter a name.';

  @override
  String get specificationNameTwice => 'This name is already used.';

  @override
  String get specificationValueMissing => 'Enter a value.';

  @override
  String get sizeTable => 'Size table';

  @override
  String get sizeTableHelp =>
      'Optional. Write the titles first, then one size per line, with commas between the cells, or paste it from a spreadsheet.';

  @override
  String get sizeTableHint => 'Size, Chest (cm), Length (cm)\nS, 90, 66\nM, 96, 68';

  @override
  String get sizeTableInvalid =>
      'Every line needs the same number of cells: 2 to 8 columns, up to 30 sizes, at most 30 characters per cell.';

  @override
  String get shopFeatured => 'Featured products';

  @override
  String get shopSectionsTitle => 'Shop page sections';

  @override
  String get shopSectionsIntro =>
      'Customers see the featured products first on your shop page, then your sections in this order. Hidden products and empty sections are not shown.';

  @override
  String get shopSectionAdd => 'Add a section';

  @override
  String get shopSectionName => 'Section name';

  @override
  String get shopSectionRename => 'Rename section';

  @override
  String get shopSectionRemove => 'Remove section';

  @override
  String get shopSectionRemoveBody => 'Only the section goes. Its products stay in your shop.';

  @override
  String get shopSectionMoveUp => 'Move up';

  @override
  String get shopSectionChoose => 'Choose products';

  @override
  String shopSectionChosen(int count, int limit) {
    return '$count of $limit chosen';
  }

  @override
  String get shopSectionHidden => 'Hidden';

  @override
  String get shopSectionEmpty => 'No products yet';

  @override
  String get shopSectionSave => 'Save';

  @override
  String get shopSectionNameMissing => 'Enter a name.';

  @override
  String get shopSectionNameTaken => 'Another section has this name.';

  @override
  String get bundlesTitle => 'Bundles';

  @override
  String get bundlesHint => 'Sell products together for less';

  @override
  String get bundlesIntro =>
      'Customers who buy all the products of a bundle together pay less. The discount is yours to bear, applies by itself at checkout, and never adds to a flash sale or a quantity discount.';

  @override
  String get bundleCreate => 'Create a bundle';

  @override
  String get bundleName => 'Name of the bundle';

  @override
  String get bundlePercent => 'Discount in percent (1-90)';

  @override
  String bundleProducts(int count) {
    return 'Choose products ($count of 5)';
  }

  @override
  String get bundleInvalid => 'Enter a name, 1 to 90 percent and choose 2 to 5 products.';

  @override
  String get bundleLimit => 'Your shop has 20 bundles already. Remove one first.';

  @override
  String get bundleBroken => 'One of its products was deleted, so nobody can buy it any more.';

  @override
  String get bundleRemove => 'Remove bundle';

  @override
  String get bundleRemoveBody =>
      'Customers can no longer buy it. Orders already placed keep their price.';

  @override
  String bundleOfferTitle(String name, int percent) {
    return '$name (-$percent%)';
  }

  @override
  String bundleFromPrice(String price) {
    return 'From $price';
  }

  @override
  String get bundleChooseOptions =>
      'Add each product with the option you want to your cart. The discount comes off at checkout.';

  @override
  String get bundleAtCheckout => 'The discount comes off at checkout when you buy them together.';

  @override
  String get bundleAddAll => 'Add all to cart';

  @override
  String get bundleDiscount => 'Bundle discount';

  @override
  String bundleLineDiscount(String amount) {
    return 'Bundle discount $amount';
  }

  @override
  String get pointsTitle => 'Loyalty points';

  @override
  String pointsBalance(int count) {
    return '$count points';
  }

  @override
  String pointsExpiring(int count, String date) {
    return '$count points expire on $date';
  }

  @override
  String pointsOwed(int count) {
    return '$count points were already spent when their order was refunded. Your next points pay them back first.';
  }

  @override
  String get pointsRules =>
      'You get 1 point for every 100 baht you pay for products, once the 14 days for returns are over. 1 point is 1 baht off, for up to half of the products in a checkout. Points last one year.';

  @override
  String get pointsEarned => 'Earned with an order';

  @override
  String get pointsSpent => 'Spent at checkout';

  @override
  String get pointsReleased => 'Back from an order that was not paid';

  @override
  String get pointsReturned => 'Back from a refunded order';

  @override
  String get pointsTakenBack => 'Taken back after a refund';

  @override
  String pointsUse(int count) {
    return 'Use $count points (-$count baht)';
  }

  @override
  String get pointsUseHint => '1 point is 1 baht, for up to half of the products';

  @override
  String get pointsUnavailable =>
      'These points can no longer be used. Check your points and try again.';

  @override
  String get expiryRemindersTitle => 'Expiry reminders';

  @override
  String get expiryRemindersBody => 'Once, before points or saved vouchers expire.';

  @override
  String get pointsExpiringNoticeTitle => 'Points about to expire';

  @override
  String pointsExpiringNoticeBody(String points, String day) {
    return '$points of your points expire soon, the first on $day.';
  }

  @override
  String get vouchersExpiringNoticeTitle => 'Use your voucher before it ends';

  @override
  String vouchersExpiringNoticeBody(String code, String shop, String day) {
    return '$code from $shop ends on $day.';
  }

  @override
  String vouchersExpiringNoticeBodyMore(String code, String shop, String day, int count) {
    return '$code from $shop ends on $day, and $count more end soon.';
  }

  @override
  String get orderReceivedButton => 'I have received it';

  @override
  String get orderReceivedTitle => 'Did everything arrive?';

  @override
  String get orderReceivedBody =>
      'The order then counts as delivered: you have 14 days from now to ask for a return, and can write a review.';

  @override
  String get orderReceivedNotYet => 'Not yet';

  @override
  String get orderReceivedYes => 'Yes, received';

  @override
  String get orderReceivedDone => 'Thank you. The order is delivered.';

  @override
  String get orderNotShipped => 'The shop has not shipped this order.';

  @override
  String get orderReceivedNoticeTitle => 'Order received';

  @override
  String orderReceivedNoticeBody(String order) {
    return 'The customer confirmed that order #$order arrived.';
  }

  @override
  String shipBy(String day) {
    return 'Ship by $day';
  }

  @override
  String shipByLate(String day) {
    return 'Should have been shipped by $day';
  }

  @override
  String get shipDueNoticeTitle => 'Orders to ship today';

  @override
  String shipDueNoticeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders should be shipped by today.',
      one: '1 order should be shipped by today.',
    );
    return '$_temp0';
  }

  @override
  String get orderLateNoticeTitle => 'Your order is taking longer';

  @override
  String orderLateNoticeBody(String shop, String order) {
    return '$shop has not shipped order #$order yet. You can ask the shop in a chat.';
  }

  @override
  String get changeProductsTitle => 'Change several products';

  @override
  String changeProductsAll(int count) {
    return 'Select all $count shown';
  }

  @override
  String get changeProductsMove => 'Change category';

  @override
  String changeProductsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products changed.',
      one: '1 product changed.',
      zero: 'They were like that already.',
    );
    return '$_temp0';
  }

  @override
  String get wishlistShareTitle => 'Share wishlist';

  @override
  String get wishlistShareExplain =>
      'Make a link to the products on your wishlist. Anyone with the link can see them, and what you add later. Your name and email are never shown.';

  @override
  String get wishlistShareOn =>
      'Your wishlist is shared. Anyone with the link sees the products on it, never your name or email. After you stop sharing, the link never works again.';

  @override
  String get wishlistShareStart => 'Make a link and share';

  @override
  String get wishlistShareSend => 'Send the link';

  @override
  String get wishlistShareStop => 'Stop sharing';

  @override
  String get wishlistShareMessage => 'Take a look at this wishlist';

  @override
  String get sharedWishlistTitle => 'Shared wishlist';

  @override
  String get sharedWishlistGone => 'This wishlist is no longer shared';

  @override
  String get sharedWishlistGoneBody => 'Ask the person who sent you the link for a new one.';

  @override
  String get sharedWishlistEmpty => 'Nothing on this wishlist yet';

  @override
  String get sharedWishlistEmptyBody => 'Products show here as soon as they are added.';

  @override
  String get cancelReasonOutOfStock => 'Out of stock';

  @override
  String get cancelReasonCannotDeliver => 'The shop cannot deliver it';

  @override
  String get cancelReasonWrongPrice => 'The price was wrong';

  @override
  String get cancelReasonCustomerAsked => 'The customer asked for it';

  @override
  String get shopCancelBody =>
      'The customer gets back everything they paid, and the products go back into your stock. This cannot be undone.';

  @override
  String get shopCancelQuestion => 'Why? The customer will see it.';

  @override
  String get shopCancelStockHint =>
      'The stock count goes up again. Correct it afterwards if you have none left.';

  @override
  String get shopCancelConfirm => 'Cancel and refund';

  @override
  String get orderCancelClosed => 'Only a paid order that is not shipped yet can be cancelled.';

  @override
  String get orderCancelledNoticeTitle => 'The shop cancelled your order';

  @override
  String orderCancelledNoticeBody(String shop, String order) {
    return '$shop cancelled order #$order. You get back everything you paid for it.';
  }

  @override
  String get shopCancelWhich => 'Which products?';

  @override
  String get shopCancelSomeBody =>
      'The customer gets back what they paid for these products, and the products go back into your stock. Ship the rest as usual. This cannot be undone.';

  @override
  String get orderPartCancelledNoticeTitle => 'The shop cancelled a part of your order';

  @override
  String orderPartCancelledNoticeBody(String shop, String order) {
    return '$shop cancelled some products of order #$order. You get back what you paid for them; the rest is still coming.';
  }

  @override
  String orderSplitFrom(String order) {
    return 'Bought in order #$order';
  }
}
