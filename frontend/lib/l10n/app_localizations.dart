import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_th.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('th')];

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String privacyPolicyVersionLabel(String version);

  /// No description provided for @privacyPolicyDraftNotice.
  ///
  /// In en, this message translates to:
  /// **'Draft text: the operator must replace this with a reviewed privacy policy before release.'**
  String get privacyPolicyDraftNotice;

  /// No description provided for @privacyPolicyCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'What we collect'**
  String get privacyPolicyCollectTitle;

  /// No description provided for @privacyPolicyCollectBody.
  ///
  /// In en, this message translates to:
  /// **'Your name, age, gender, email, profile photo, delivery addresses and phone numbers, orders, reviews, wishlist, followed shops, support messages and the products you view.'**
  String get privacyPolicyCollectBody;

  /// No description provided for @privacyPolicyUseTitle.
  ///
  /// In en, this message translates to:
  /// **'Why we use it'**
  String get privacyPolicyUseTitle;

  /// No description provided for @privacyPolicyUseBody.
  ///
  /// In en, this message translates to:
  /// **'To run your account, deliver orders, take payments through our payment provider, handle refunds and support, and keep the marketplace safe. Marketing messages are sent only if you agree.'**
  String get privacyPolicyUseBody;

  /// No description provided for @privacyPolicyShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Who sees it'**
  String get privacyPolicyShareTitle;

  /// No description provided for @privacyPolicyShareBody.
  ///
  /// In en, this message translates to:
  /// **'Sellers see the name, address and phone number needed to deliver your order. Reviews show your name. We do not sell your data.'**
  String get privacyPolicyShareBody;

  /// No description provided for @privacyPolicyRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get privacyPolicyRightsTitle;

  /// No description provided for @privacyPolicyRightsBody.
  ///
  /// In en, this message translates to:
  /// **'You can see and correct your profile, download a copy of your data, withdraw marketing consent and delete your account from Profile > Privacy & data.'**
  String get privacyPolicyRightsBody;

  /// No description provided for @registerAcceptPrivacy.
  ///
  /// In en, this message translates to:
  /// **'I have read and accept the privacy policy'**
  String get registerAcceptPrivacy;

  /// No description provided for @registerAcceptPrivacyRequired.
  ///
  /// In en, this message translates to:
  /// **'Accept the privacy policy to create an account'**
  String get registerAcceptPrivacyRequired;

  /// No description provided for @registerMarketingOptIn.
  ///
  /// In en, this message translates to:
  /// **'Send me promotions and news (optional)'**
  String get registerMarketingOptIn;

  /// No description provided for @readPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy policy'**
  String get readPrivacyPolicy;

  /// No description provided for @privacyPolicyOutdated.
  ///
  /// In en, this message translates to:
  /// **'The privacy policy was updated. Update the app and try again.'**
  String get privacyPolicyOutdated;

  /// No description provided for @privacySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get privacySettingsTitle;

  /// No description provided for @privacyPolicyAccepted.
  ///
  /// In en, this message translates to:
  /// **'You accepted the privacy policy (version {version}).'**
  String privacyPolicyAccepted(String version);

  /// No description provided for @privacyPolicyNeedsAcceptance.
  ///
  /// In en, this message translates to:
  /// **'Please review and accept the current privacy policy.'**
  String get privacyPolicyNeedsAcceptance;

  /// No description provided for @acceptPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Accept privacy policy'**
  String get acceptPrivacyPolicy;

  /// No description provided for @marketingConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Promotions and news'**
  String get marketingConsentTitle;

  /// No description provided for @marketingConsentBody.
  ///
  /// In en, this message translates to:
  /// **'Offers and marketplace news by email and notifications. You can turn this off at any time.'**
  String get marketingConsentBody;

  /// No description provided for @marketingConsentSaved.
  ///
  /// In en, this message translates to:
  /// **'Your choice was saved.'**
  String get marketingConsentSaved;

  /// No description provided for @exportDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get exportDataTitle;

  /// No description provided for @exportDataBody.
  ///
  /// In en, this message translates to:
  /// **'A JSON file with your profile, addresses, orders, refunds, support tickets, reviews, wishlist, followed shops and notifications.'**
  String get exportDataBody;

  /// No description provided for @exportDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare your data. Please try again.'**
  String get exportDataFailed;

  /// No description provided for @privacySettingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your privacy settings.'**
  String get privacySettingsLoadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @insufficientStock.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock is available. Reduce the quantity and try again.'**
  String get insufficientStock;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account cannot be undone.'**
  String get deleteAccountIntro;

  /// No description provided for @deleteAccountErased.
  ///
  /// In en, this message translates to:
  /// **'Your profile, saved addresses, cart, wishlist, followed shops and notifications are deleted, and you are signed out everywhere.'**
  String get deleteAccountErased;

  /// No description provided for @deleteAccountKept.
  ///
  /// In en, this message translates to:
  /// **'Past orders and reviews are kept for accounting and other shoppers, shown as \"Deleted user\" without your phone number.'**
  String get deleteAccountKept;

  /// No description provided for @deleteAccountBlockers.
  ///
  /// In en, this message translates to:
  /// **'You cannot delete the account while an order is unpaid, being prepared or shipped, or a refund is in progress.'**
  String get deleteAccountBlockers;

  /// No description provided for @deleteAccountPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get deleteAccountPasswordLabel;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand that this cannot be undone'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountSubmit.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountSubmit;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @deleteAccountOpenActivity.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel open orders and refund requests first.'**
  String get deleteAccountOpenActivity;

  /// No description provided for @deleteAccountSeller.
  ///
  /// In en, this message translates to:
  /// **'Seller accounts are closed through support. Please contact us.'**
  String get deleteAccountSeller;

  /// No description provided for @deleteAccountAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin accounts cannot be deleted from the app.'**
  String get deleteAccountAdmin;

  /// No description provided for @passwordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Password is incorrect'**
  String get passwordIncorrect;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email and we will send a 6-digit code.'**
  String get forgotPasswordIntro;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get emailInvalid;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @resendCodeIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendCodeIn(int seconds);

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'If an account uses {email}, a code is on its way. It expires in 10 minutes.'**
  String codeSentTo(String email);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get codeInvalid;

  /// No description provided for @codeIncorrect.
  ///
  /// In en, this message translates to:
  /// **'The code is wrong or has expired. Request a new one if needed.'**
  String get codeIncorrect;

  /// No description provided for @codeRecentlySent.
  ///
  /// In en, this message translates to:
  /// **'A code was sent recently. Wait a minute before requesting another.'**
  String get codeRecentlySent;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get changeEmail;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password reset. Sign in with your new password.'**
  String get passwordResetDone;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailIntro.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit code to {email}.'**
  String verifyEmailIntro(String email);

  /// No description provided for @verifyEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent. Check your inbox.'**
  String get verifyEmailSent;

  /// No description provided for @verifyEmailSubmit.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyEmailSubmit;

  /// No description provided for @emailVerifiedDone.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get emailVerifiedDone;

  /// No description provided for @emailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Email not verified'**
  String get emailNotVerified;

  /// No description provided for @verifyEmailAction.
  ///
  /// In en, this message translates to:
  /// **'Verify now'**
  String get verifyEmailAction;

  /// No description provided for @sellerApplyNeedsVerifiedEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify your email before applying as a seller.'**
  String get sellerApplyNeedsVerifiedEmail;

  /// Address book screen title and profile entry
  ///
  /// In en, this message translates to:
  /// **'Delivery addresses'**
  String get addressBookTitle;

  /// No description provided for @addressAdd.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addressAdd;

  /// No description provided for @addressNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New address'**
  String get addressNewTitle;

  /// No description provided for @addressEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get addressEditTitle;

  /// No description provided for @addressEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses'**
  String get addressEmptyTitle;

  /// No description provided for @addressEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a delivery address to check out faster.'**
  String get addressEmptyMessage;

  /// No description provided for @addressDefaultBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressDefaultBadge;

  /// No description provided for @addressNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Add a phone number and full address details'**
  String get addressNeedsReview;

  /// No description provided for @addressComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get addressComplete;

  /// No description provided for @addressSetDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get addressSetDefault;

  /// No description provided for @addressEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get addressEdit;

  /// No description provided for @addressDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get addressDelete;

  /// No description provided for @addressDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get addressDeleteConfirmTitle;

  /// No description provided for @addressDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Orders already placed keep their delivery address.'**
  String get addressDeleteConfirmMessage;

  /// No description provided for @addressCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get addressCancel;

  /// No description provided for @addressDeleted.
  ///
  /// In en, this message translates to:
  /// **'Address deleted'**
  String get addressDeleted;

  /// No description provided for @addressSaved.
  ///
  /// In en, this message translates to:
  /// **'Address saved'**
  String get addressSaved;

  /// No description provided for @addressSave.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get addressSave;

  /// No description provided for @addressActions.
  ///
  /// In en, this message translates to:
  /// **'Address actions'**
  String get addressActions;

  /// No description provided for @addressRecipientLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipient name'**
  String get addressRecipientLabel;

  /// No description provided for @addressPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get addressPhoneLabel;

  /// No description provided for @addressPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 0812345678'**
  String get addressPhoneHint;

  /// No description provided for @addressLine1Label.
  ///
  /// In en, this message translates to:
  /// **'House no., building, street'**
  String get addressLine1Label;

  /// No description provided for @addressLine2Label.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get addressLine2Label;

  /// No description provided for @addressSubdistrictLabel.
  ///
  /// In en, this message translates to:
  /// **'Subdistrict'**
  String get addressSubdistrictLabel;

  /// No description provided for @addressDistrictLabel.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get addressDistrictLabel;

  /// No description provided for @addressProvinceLabel.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get addressProvinceLabel;

  /// No description provided for @addressPostalCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get addressPostalCodeLabel;

  /// No description provided for @addressMakeDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Use as my default address'**
  String get addressMakeDefaultLabel;

  /// No description provided for @addressRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get addressRequiredError;

  /// No description provided for @addressPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Enter a Thai phone number, e.g. 0812345678'**
  String get addressPhoneError;

  /// No description provided for @addressPostalCodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a 5-digit postal code'**
  String get addressPostalCodeError;

  /// No description provided for @addressBookFull.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 10 addresses.'**
  String get addressBookFull;

  /// No description provided for @addressRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get addressRetry;

  /// No description provided for @checkoutDeliverTo.
  ///
  /// In en, this message translates to:
  /// **'Deliver to'**
  String get checkoutDeliverTo;

  /// No description provided for @checkoutChangeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get checkoutChangeAddress;

  /// No description provided for @checkoutChooseAddress.
  ///
  /// In en, this message translates to:
  /// **'Choose a delivery address'**
  String get checkoutChooseAddress;

  /// No description provided for @checkoutManageAddresses.
  ///
  /// In en, this message translates to:
  /// **'Manage addresses'**
  String get checkoutManageAddresses;

  /// No description provided for @checkoutAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a delivery address before placing your order.'**
  String get checkoutAddressRequired;

  /// No description provided for @checkoutLegacyAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Save it as a full address with a phone number for smoother delivery.'**
  String get checkoutLegacyAddressHint;

  /// No description provided for @orderShipTo.
  ///
  /// In en, this message translates to:
  /// **'Ship to'**
  String get orderShipTo;

  /// No description provided for @increaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get increaseQuantity;

  /// No description provided for @decreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get decreaseQuantity;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ShopApp'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @thai.
  ///
  /// In en, this message translates to:
  /// **'Thai'**
  String get thai;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @adminDashboard.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminDashboard;

  /// No description provided for @sellerDashboard.
  ///
  /// In en, this message translates to:
  /// **'Seller Dashboard'**
  String get sellerDashboard;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results'**
  String get noResults;

  /// No description provided for @deleteProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete product?'**
  String get deleteProductTitle;

  /// No description provided for @deleteProductMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the product from the store. This action cannot be undone.'**
  String get deleteProductMessage;

  /// No description provided for @banUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Ban this user?'**
  String get banUserTitle;

  /// No description provided for @banUserMessage.
  ///
  /// In en, this message translates to:
  /// **'The user will no longer be able to use the marketplace until an admin unbans them.'**
  String get banUserMessage;

  /// No description provided for @unbanUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Unban this user?'**
  String get unbanUserTitle;

  /// No description provided for @unbanUserMessage.
  ///
  /// In en, this message translates to:
  /// **'The user will regain access to the marketplace.'**
  String get unbanUserMessage;

  /// No description provided for @stockReservation.
  ///
  /// In en, this message translates to:
  /// **'Stock reservation'**
  String get stockReservation;

  /// Customer-visible stock reservation status
  ///
  /// In en, this message translates to:
  /// **'{status, select, reserved{Reserved} committed{Confirmed} released{Released} mixed{Partially updated} unavailable{Unavailable} other{Unknown}}'**
  String reservationStatus(String status);

  /// Expiration time for a temporary stock reservation
  ///
  /// In en, this message translates to:
  /// **'Reserved until {time}'**
  String reservationExpiresAt(String time);

  /// Live countdown for a temporary stock reservation
  ///
  /// In en, this message translates to:
  /// **'Time remaining: {time}'**
  String reservationTimeRemaining(String time);

  /// No description provided for @reservationExpiredRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Reservation expired — checking payment status…'**
  String get reservationExpiredRefreshing;

  /// Quantity and reservation state for one checkout line
  ///
  /// In en, this message translates to:
  /// **'{quantity, plural, =1{1 item · {status}} other{{quantity} items · {status}}}'**
  String reservationLineStatus(int quantity, String status);

  /// No description provided for @noInventoryMovements.
  ///
  /// In en, this message translates to:
  /// **'No inventory movements yet'**
  String get noInventoryMovements;

  /// No description provided for @inventoryMovementEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Reservations, releases, and payment confirmations will appear here.'**
  String get inventoryMovementEmptyMessage;

  /// Seller-visible inventory movement type
  ///
  /// In en, this message translates to:
  /// **'{type, select, reserved{Reserved} committed{Payment confirmed} released{Released} other{Stock updated}}'**
  String inventoryMovementType(String type);

  /// Change-password screen title and profile action
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Changing your password signs you out on every other device.'**
  String get changePasswordIntro;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPasswordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @confirmNewPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPasswordLabel;

  /// Helper text describing the customer password rule
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, with a letter and a number'**
  String get passwordPolicyHint;

  /// No description provided for @passwordPolicyError.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters, including a letter and a number'**
  String get passwordPolicyError;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password'**
  String get currentPasswordRequired;

  /// No description provided for @currentPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect'**
  String get currentPasswordIncorrect;

  /// No description provided for @passwordUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Choose a password different from your current one'**
  String get passwordUnchanged;

  /// No description provided for @passwordsMustMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords must match'**
  String get passwordsMustMatch;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Other devices have been signed out.'**
  String get passwordChanged;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Accessibility label for an inventory stock delta
  ///
  /// In en, this message translates to:
  /// **'Available stock change {delta}'**
  String inventoryDelta(String delta);

  /// No description provided for @unpaidOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your payment'**
  String get unpaidOrderTitle;

  /// No description provided for @unpaidOrderBody.
  ///
  /// In en, this message translates to:
  /// **'Pay before the stock reservation expires, or cancel to release the items.'**
  String get unpaidOrderBody;

  /// No description provided for @payAgainButton.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payAgainButton;

  /// No description provided for @cancelOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get cancelOrderButton;

  /// No description provided for @cancelOrderConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get cancelOrderConfirmTitle;

  /// No description provided for @cancelOrderConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The reserved items go back on sale and any coupon you used is returned.'**
  String get cancelOrderConfirmBody;

  /// Warning that cancelling one order cancels every order of its checkout
  ///
  /// In en, this message translates to:
  /// **'This checkout created {count} orders from different shops. All of them will be cancelled.'**
  String cancelOrderConfirmMultiple(int count);

  /// No description provided for @cancelOrderKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get cancelOrderKeep;

  /// Confirmation after the customer cancelled unpaid orders
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Order cancelled} other{{count} orders cancelled}}'**
  String ordersCancelled(int count);

  /// No description provided for @payAgainSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Payment submitted. This page updates when it is confirmed.'**
  String get payAgainSucceeded;

  /// No description provided for @payAgainSheetClosed.
  ///
  /// In en, this message translates to:
  /// **'Payment not completed. You can pay again before the reservation expires.'**
  String get payAgainSheetClosed;

  /// No description provided for @orderNotPending.
  ///
  /// In en, this message translates to:
  /// **'This order is no longer awaiting payment. It has been refreshed.'**
  String get orderNotPending;

  /// No description provided for @paymentInProgress.
  ///
  /// In en, this message translates to:
  /// **'Your payment is already being processed, so the order cannot be cancelled. Check again shortly.'**
  String get paymentInProgress;

  /// No description provided for @reservationExpiredCancelled.
  ///
  /// In en, this message translates to:
  /// **'The reservation expired and the order was cancelled.'**
  String get reservationExpiredCancelled;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'th'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'th':
      return AppLocalizationsTh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
