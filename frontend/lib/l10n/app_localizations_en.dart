// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get insufficientStock =>
      'Not enough stock is available. Reduce the quantity and try again.';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountIntro => 'Deleting your account cannot be undone.';

  @override
  String get deleteAccountErased =>
      'Your profile, saved addresses, cart, wishlist, followed shops and notifications are deleted, and you are signed out everywhere.';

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
  String get orderShipTo => 'Ship to';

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
    String _temp0 = intl.Intl.selectLogic(
      status,
      {
        'reserved': 'Reserved',
        'committed': 'Confirmed',
        'released': 'Released',
        'mixed': 'Partially updated',
        'unavailable': 'Unavailable',
        'other': 'Unknown',
      },
    );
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
    String _temp0 = intl.Intl.selectLogic(
      type,
      {
        'reserved': 'Reserved',
        'committed': 'Payment confirmed',
        'released': 'Released',
        'other': 'Stock updated',
      },
    );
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
}
