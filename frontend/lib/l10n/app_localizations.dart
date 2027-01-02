import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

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
  /// **'Your name, age, gender, email, profile photo, delivery addresses and phone numbers, orders and your notes to the shop, saved vouchers, loyalty points, returns and the photos in them, reviews and their photos, questions, chats with shops and the photos in them, reports, wishlist, followed shops, support messages and the photos in them, the products you view, the app language when you order, the devices you sign in on (model or browser, and when), your work for a shop and what you do there, and an identifier of your device for notifications.'**
  String get privacyPolicyCollectBody;

  /// No description provided for @privacyPolicyUseTitle.
  ///
  /// In en, this message translates to:
  /// **'Why we use it'**
  String get privacyPolicyUseTitle;

  /// No description provided for @privacyPolicyUseBody.
  ///
  /// In en, this message translates to:
  /// **'To run your account, deliver orders, take payments through our payment provider, handle refunds, returns and support, and keep the marketplace safe. We suggest products from the ones you viewed or saved, and from what many customers bought together; this stays inside the marketplace. At checkout we name the saved voucher that takes the most off. Your paid orders earn you loyalty points. We email you about your orders and notify you on your device; you can turn both off under Notifications. A few days after a delivery we remind you once to review what you bought, unless you turn that off there. When you leave products in your cart for a few days, we remind you once, which you can turn off there too. We also remind you once before loyalty points or saved vouchers expire, unless you turn that off there. Shops you follow can send you short news, at most two a week each, which you can also turn off there. When you change your email address, we send a code to the new one and tell the old one. When a new device signs in to your account, we always tell you in the app and, once your address is confirmed, by email. The app keeps pages you opened on your device to show them without a connection, until you sign out. Marketing messages are sent only if you agree.'**
  String get privacyPolicyUseBody;

  /// No description provided for @privacyPolicyShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Who sees it'**
  String get privacyPolicyShareTitle;

  /// No description provided for @privacyPolicyShareBody.
  ///
  /// In en, this message translates to:
  /// **'Sellers, and the staff they allow, see the name, address and phone number needed to deliver your order, your note to them, and what you write or send to them in a chat. Anyone who has the link to a photo can open it. If you share your wishlist by a link, anyone with the link sees its products, never your name. If you work for a shop, its owner sees your name, your email address and, for 90 days, what you did for the shop. Reviews and questions show your name. If someone reports a chat message, our team sees that message and its photo only. We do not sell your data.'**
  String get privacyPolicyShareBody;

  /// No description provided for @privacyPolicyRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get privacyPolicyRightsTitle;

  /// No description provided for @privacyPolicyRightsBody.
  ///
  /// In en, this message translates to:
  /// **'You can see and correct your profile, download a copy of your data, withdraw marketing consent and delete your account from Profile > Privacy & data, and sign out your devices from Profile > Signed-in devices.'**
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
  /// **'Your profile, saved addresses, cart, wishlist, followed shops, support messages and notifications are deleted, and you are signed out everywhere.'**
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
  /// **'Your payment is already being processed. This order updates when it completes.'**
  String get paymentInProgress;

  /// No description provided for @reservationExpiredCancelled.
  ///
  /// In en, this message translates to:
  /// **'The reservation expired and the order was cancelled.'**
  String get reservationExpiredCancelled;

  /// No description provided for @imageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That photo is too large. Choose one under 10 MB.'**
  String get imageTooLarge;

  /// No description provided for @imageUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo…'**
  String get imageUploading;

  /// No description provided for @imageUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be uploaded. Try again.'**
  String get imageUploadFailed;

  /// No description provided for @shippingLabel.
  ///
  /// In en, this message translates to:
  /// **'Shipping'**
  String get shippingLabel;

  /// No description provided for @shippingFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get shippingFree;

  /// No description provided for @shippingCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating…'**
  String get shippingCalculating;

  /// No description provided for @shippingFeeField.
  ///
  /// In en, this message translates to:
  /// **'Shipping fee per order (THB)'**
  String get shippingFeeField;

  /// No description provided for @shippingFeeHelp.
  ///
  /// In en, this message translates to:
  /// **'0 ships free. Charged once per order from your shop.'**
  String get shippingFeeHelp;

  /// No description provided for @freeShippingMinField.
  ///
  /// In en, this message translates to:
  /// **'Free shipping from (THB)'**
  String get freeShippingMinField;

  /// No description provided for @freeShippingMinHelp.
  ///
  /// In en, this message translates to:
  /// **'Orders with at least this much merchandise ship free. Leave 0 to always charge.'**
  String get freeShippingMinHelp;

  /// No description provided for @shippingFeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 1,000 baht.'**
  String get shippingFeeInvalid;

  /// No description provided for @freeShippingMinInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 1,000,000 baht.'**
  String get freeShippingMinInvalid;

  /// No description provided for @orderTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Order progress'**
  String get orderTimelineTitle;

  /// No description provided for @orderTimelinePlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get orderTimelinePlaced;

  /// No description provided for @orderTimelinePaid.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed'**
  String get orderTimelinePaid;

  /// No description provided for @orderTimelineProcessing.
  ///
  /// In en, this message translates to:
  /// **'Shop is preparing your order'**
  String get orderTimelineProcessing;

  /// No description provided for @orderTimelineShipped.
  ///
  /// In en, this message translates to:
  /// **'Shipped'**
  String get orderTimelineShipped;

  /// No description provided for @orderTimelineDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderTimelineDelivered;

  /// No description provided for @orderTimelineCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderTimelineCancelled;

  /// No description provided for @orderTimelineRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderTimelineRefunded;

  /// No description provided for @orderTimelineDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get orderTimelineDone;

  /// No description provided for @orderTimelineWaiting.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get orderTimelineWaiting;

  /// No description provided for @copyTrackingNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy tracking number'**
  String get copyTrackingNumber;

  /// No description provided for @trackingCopied.
  ///
  /// In en, this message translates to:
  /// **'Tracking number copied'**
  String get trackingCopied;

  /// No description provided for @sellerShipTo.
  ///
  /// In en, this message translates to:
  /// **'Ship to'**
  String get sellerShipTo;

  /// No description provided for @copyDeliveryDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy delivery details'**
  String get copyDeliveryDetails;

  /// No description provided for @deliveryDetailsCopied.
  ///
  /// In en, this message translates to:
  /// **'Delivery details copied'**
  String get deliveryDetailsCopied;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @approveSeller.
  ///
  /// In en, this message translates to:
  /// **'Approve seller'**
  String get approveSeller;

  /// No description provided for @unbanUser.
  ///
  /// In en, this message translates to:
  /// **'Unban user'**
  String get unbanUser;

  /// No description provided for @banUser.
  ///
  /// In en, this message translates to:
  /// **'Ban user'**
  String get banUser;

  /// No description provided for @tryAnotherSearchOrPullDown.
  ///
  /// In en, this message translates to:
  /// **'Try another search or pull down to refresh.'**
  String get tryAnotherSearchOrPullDown;

  /// No description provided for @unban.
  ///
  /// In en, this message translates to:
  /// **'Unban'**
  String get unban;

  /// No description provided for @ban.
  ///
  /// In en, this message translates to:
  /// **'Ban'**
  String get ban;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @signInToContinueShopping.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue shopping.'**
  String get signInToContinueShopping;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get signingIn;

  /// No description provided for @twoFactorCode.
  ///
  /// In en, this message translates to:
  /// **'Authenticator or recovery code'**
  String get twoFactorCode;

  /// No description provided for @twoFactorCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Your account uses two-step sign-in'**
  String get twoFactorCodeHelp;

  /// No description provided for @twoFactorCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or was already used. Wait for the next one.'**
  String get twoFactorCodeInvalid;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @donTHaveAnAccountRegister.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register'**
  String get donTHaveAnAccountRegister;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @buyerAccount.
  ///
  /// In en, this message translates to:
  /// **'Buyer account'**
  String get buyerAccount;

  /// No description provided for @createYourShoppingProfile.
  ///
  /// In en, this message translates to:
  /// **'Create your shopping profile.'**
  String get createYourShoppingProfile;

  /// No description provided for @personalDetails.
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get personalDetails;

  /// No description provided for @profilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @lastname.
  ///
  /// In en, this message translates to:
  /// **'Lastname'**
  String get lastname;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @mustBeAtLeast18.
  ///
  /// In en, this message translates to:
  /// **'Must be at least 18'**
  String get mustBeAtLeast18;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @deliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get deliveryAddress;

  /// No description provided for @signInDetails.
  ///
  /// In en, this message translates to:
  /// **'Sign-in details'**
  String get signInDetails;

  /// No description provided for @validEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Valid email required'**
  String get validEmailRequired;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @creating.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get creating;

  /// No description provided for @createAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountButton;

  /// No description provided for @alreadyHaveAnAccountLogin.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Login'**
  String get alreadyHaveAnAccountLogin;

  /// No description provided for @accountCreatedYouAreSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Account created. You are signed in.'**
  String get accountCreatedYouAreSignedIn;

  /// No description provided for @registrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Registration failed'**
  String get registrationFailed;

  /// No description provided for @myCart.
  ///
  /// In en, this message translates to:
  /// **'My Cart'**
  String get myCart;

  /// No description provided for @yourCartIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get yourCartIsEmpty;

  /// No description provided for @addProductsFromTheHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Add products from the home screen when you are ready.'**
  String get addProductsFromTheHomeScreen;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @userStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All users'**
  String get userStatusAll;

  /// No description provided for @userStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get userStatusActive;

  /// No description provided for @userStatusBanned.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get userStatusBanned;

  /// No description provided for @userStatusAdmins.
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get userStatusAdmins;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @paymentDidNotFinishButYour.
  ///
  /// In en, this message translates to:
  /// **'Payment did not finish, but your order was created. Open it to retry or check its status.'**
  String get paymentDidNotFinishButYour;

  /// No description provided for @viewOrder.
  ///
  /// In en, this message translates to:
  /// **'View order'**
  String get viewOrder;

  /// No description provided for @paymentSubmittedOrderStatusUpdatesAfter.
  ///
  /// In en, this message translates to:
  /// **'Payment submitted. Order status updates after confirmation.'**
  String get paymentSubmittedOrderStatusUpdatesAfter;

  /// When an order should arrive.
  ///
  /// In en, this message translates to:
  /// **'Arrives {days}'**
  String deliveryEstimate(String days);

  /// No description provided for @namedDeliveryEstimate.
  ///
  /// In en, this message translates to:
  /// **'{shop}: arrives {days}'**
  String namedDeliveryEstimate(String shop, String days);

  /// No description provided for @deliveryDayRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {until}'**
  String deliveryDayRange(String from, String until);

  /// No description provided for @deliveryTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery times'**
  String get deliveryTimesTitle;

  /// No description provided for @deliveryTimesHelp.
  ///
  /// In en, this message translates to:
  /// **'Customers see between which days an order should arrive. Packing days skip your days off; days on the way count every day. Leave all three empty to show no dates.'**
  String get deliveryTimesHelp;

  /// No description provided for @packingDaysField.
  ///
  /// In en, this message translates to:
  /// **'Working days until you hand over the parcel'**
  String get packingDaysField;

  /// No description provided for @packingDaysInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to {days} days.'**
  String packingDaysInvalid(int days);

  /// No description provided for @deliveryMinDaysField.
  ///
  /// In en, this message translates to:
  /// **'Shortest delivery, in days'**
  String get deliveryMinDaysField;

  /// No description provided for @deliveryMaxDaysField.
  ///
  /// In en, this message translates to:
  /// **'Longest delivery, in days'**
  String get deliveryMaxDaysField;

  /// No description provided for @deliveryDaysInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to {days} days.'**
  String deliveryDaysInvalid(int days);

  /// No description provided for @deliveryMaxBelowMin.
  ///
  /// In en, this message translates to:
  /// **'The longest delivery cannot be below the shortest.'**
  String get deliveryMaxBelowMin;

  /// No description provided for @standardDelivery.
  ///
  /// In en, this message translates to:
  /// **'Standard Delivery'**
  String get standardDelivery;

  /// No description provided for @domesticShipping.
  ///
  /// In en, this message translates to:
  /// **'Domestic shipping'**
  String get domesticShipping;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @secureCashlessPayment.
  ///
  /// In en, this message translates to:
  /// **'Secure cashless payment'**
  String get secureCashlessPayment;

  /// No description provided for @nothingToCheckout.
  ///
  /// In en, this message translates to:
  /// **'Nothing to checkout'**
  String get nothingToCheckout;

  /// No description provided for @addAProductBeforePlacingAn.
  ///
  /// In en, this message translates to:
  /// **'Add a product before placing an order.'**
  String get addAProductBeforePlacingAn;

  /// No description provided for @seller.
  ///
  /// In en, this message translates to:
  /// **'Seller'**
  String get seller;

  /// No description provided for @shopAndPlatformVouchers.
  ///
  /// In en, this message translates to:
  /// **'Shop and platform vouchers'**
  String get shopAndPlatformVouchers;

  /// No description provided for @shopVoucher.
  ///
  /// In en, this message translates to:
  /// **'Shop voucher'**
  String get shopVoucher;

  /// No description provided for @platformVoucher.
  ///
  /// In en, this message translates to:
  /// **'Platform voucher'**
  String get platformVoucher;

  /// No description provided for @applyVouchers.
  ///
  /// In en, this message translates to:
  /// **'Apply vouchers'**
  String get applyVouchers;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @placeOrderPay.
  ///
  /// In en, this message translates to:
  /// **'Place order & pay'**
  String get placeOrderPay;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @readAll.
  ///
  /// In en, this message translates to:
  /// **'Read all'**
  String get readAll;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotifications;

  /// No description provided for @paymentAndShippingUpdatesWillAppear.
  ///
  /// In en, this message translates to:
  /// **'Payment and shipping updates will appear here.'**
  String get paymentAndShippingUpdatesWillAppear;

  /// No description provided for @refundRequests.
  ///
  /// In en, this message translates to:
  /// **'Refund requests'**
  String get refundRequests;

  /// No description provided for @noRefundRequests.
  ///
  /// In en, this message translates to:
  /// **'No refund requests'**
  String get noRefundRequests;

  /// No description provided for @eligibleDeliveredOrdersCanBeRequested.
  ///
  /// In en, this message translates to:
  /// **'Eligible delivered orders can be requested from order details.'**
  String get eligibleDeliveredOrdersCanBeRequested;

  /// No description provided for @refundProcessing.
  ///
  /// In en, this message translates to:
  /// **'Refund processing'**
  String get refundProcessing;

  /// No description provided for @refundCompleted.
  ///
  /// In en, this message translates to:
  /// **'Refund completed'**
  String get refundCompleted;

  /// No description provided for @refundNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Refund needs attention'**
  String get refundNeedsAttention;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request rejected'**
  String get requestRejected;

  /// No description provided for @underManualReview.
  ///
  /// In en, this message translates to:
  /// **'Under manual review'**
  String get underManualReview;

  /// No description provided for @requestReceived.
  ///
  /// In en, this message translates to:
  /// **'Request received'**
  String get requestReceived;

  /// No description provided for @thePaymentProviderIsProcessingYour.
  ///
  /// In en, this message translates to:
  /// **'The payment provider is processing your refund. This page refreshes automatically.'**
  String get thePaymentProviderIsProcessingYour;

  /// No description provided for @theProviderConfirmedYourRefund.
  ///
  /// In en, this message translates to:
  /// **'The provider confirmed your refund.'**
  String get theProviderConfirmedYourRefund;

  /// No description provided for @theProviderCouldNotCompleteThis.
  ///
  /// In en, this message translates to:
  /// **'The provider could not complete this refund. Support can review it without charging you again.'**
  String get theProviderCouldNotCompleteThis;

  /// No description provided for @theRequestDidNotMeetThe.
  ///
  /// In en, this message translates to:
  /// **'The request did not meet the refund policy.'**
  String get theRequestDidNotMeetThe;

  /// No description provided for @weWillNotifyYouWhenThe.
  ///
  /// In en, this message translates to:
  /// **'We will notify you when the review status changes.'**
  String get weWillNotifyYouWhenThe;

  /// No description provided for @customerSupport.
  ///
  /// In en, this message translates to:
  /// **'Customer support'**
  String get customerSupport;

  /// No description provided for @newTicket.
  ///
  /// In en, this message translates to:
  /// **'New ticket'**
  String get newTicket;

  /// No description provided for @noSupportTickets.
  ///
  /// In en, this message translates to:
  /// **'No support tickets'**
  String get noSupportTickets;

  /// No description provided for @createATicketWhenYouNeed.
  ///
  /// In en, this message translates to:
  /// **'Create a ticket when you need help with an order or account.'**
  String get createATicketWhenYouNeed;

  /// No description provided for @wishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlist;

  /// No description provided for @yourWishlistIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your wishlist is empty'**
  String get yourWishlistIsEmpty;

  /// No description provided for @saveProductsHereSoYouCan.
  ///
  /// In en, this message translates to:
  /// **'Save products here so you can find them quickly.'**
  String get saveProductsHereSoYouCan;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @discoverProducts.
  ///
  /// In en, this message translates to:
  /// **'Discover products'**
  String get discoverProducts;

  /// No description provided for @curatedPicksFromTrustedSellers.
  ///
  /// In en, this message translates to:
  /// **'Curated picks from trusted sellers.'**
  String get curatedPicksFromTrustedSellers;

  /// No description provided for @searchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchProducts;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get noProductsYet;

  /// No description provided for @productsWillAppearHereAfterSellers.
  ///
  /// In en, this message translates to:
  /// **'Products will appear here after sellers add them.'**
  String get productsWillAppearHereAfterSellers;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrders;

  /// No description provided for @customerSupportMenu.
  ///
  /// In en, this message translates to:
  /// **'Customer Support'**
  String get customerSupportMenu;

  /// No description provided for @refundRequestsMenu.
  ///
  /// In en, this message translates to:
  /// **'Refund Requests'**
  String get refundRequestsMenu;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @recentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get recentlyViewed;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrdersYet;

  /// No description provided for @placedOrdersWillAppearHerePull.
  ///
  /// In en, this message translates to:
  /// **'Placed orders will appear here. Pull down to refresh.'**
  String get placedOrdersWillAppearHerePull;

  /// No description provided for @orderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order Details'**
  String get orderDetails;

  /// No description provided for @thisPageRefreshesWhilePaymentConfirmation.
  ///
  /// In en, this message translates to:
  /// **'This page refreshes while payment confirmation is pending.'**
  String get thisPageRefreshesWhilePaymentConfirmation;

  /// No description provided for @pullDownAtAnyTimeTo.
  ///
  /// In en, this message translates to:
  /// **'Pull down at any time to refresh this order.'**
  String get pullDownAtAnyTimeTo;

  /// No description provided for @requestRefund.
  ///
  /// In en, this message translates to:
  /// **'Request refund'**
  String get requestRefund;

  /// No description provided for @refundRequestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Refund request submitted'**
  String get refundRequestSubmitted;

  /// No description provided for @productDetail.
  ///
  /// In en, this message translates to:
  /// **'Product Detail'**
  String get productDetail;

  /// No description provided for @removeFromWishlist.
  ///
  /// In en, this message translates to:
  /// **'Remove from wishlist'**
  String get removeFromWishlist;

  /// No description provided for @addToWishlist.
  ///
  /// In en, this message translates to:
  /// **'Add to wishlist'**
  String get addToWishlist;

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @chooseAnOption.
  ///
  /// In en, this message translates to:
  /// **'Choose an option'**
  String get chooseAnOption;

  /// No description provided for @selectAnAvailableOptionBeforePurchasing.
  ///
  /// In en, this message translates to:
  /// **'Select an available option before purchasing.'**
  String get selectAnAvailableOptionBeforePurchasing;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @noProductDescriptionHasBeenAdded.
  ///
  /// In en, this message translates to:
  /// **'No product description has been added yet.'**
  String get noProductDescriptionHasBeenAdded;

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get addedToCart;

  /// No description provided for @chooseAnOptionToContinue.
  ///
  /// In en, this message translates to:
  /// **'Choose an option to continue'**
  String get chooseAnOptionToContinue;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCart;

  /// No description provided for @buyNow.
  ///
  /// In en, this message translates to:
  /// **'Buy Now'**
  String get buyNow;

  /// No description provided for @verifiedReviews.
  ///
  /// In en, this message translates to:
  /// **'Verified reviews'**
  String get verifiedReviews;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get noReviewsYet;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get saveProfile;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @applyAsSeller.
  ///
  /// In en, this message translates to:
  /// **'Apply as Seller'**
  String get applyAsSeller;

  /// No description provided for @sellerApplicationPending.
  ///
  /// In en, this message translates to:
  /// **'Seller application pending'**
  String get sellerApplicationPending;

  /// No description provided for @pleaseCompleteNameAgeAndGender.
  ///
  /// In en, this message translates to:
  /// **'Please complete name, age, and gender.'**
  String get pleaseCompleteNameAgeAndGender;

  /// No description provided for @shopName.
  ///
  /// In en, this message translates to:
  /// **'Shop Name'**
  String get shopName;

  /// No description provided for @shopLocation.
  ///
  /// In en, this message translates to:
  /// **'Shop Location'**
  String get shopLocation;

  /// No description provided for @taxPayerNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax Payer Number'**
  String get taxPayerNumber;

  /// No description provided for @yourApplicationWillBeReviewedThis.
  ///
  /// In en, this message translates to:
  /// **'Your application will be reviewed. This is for verification purposes.'**
  String get yourApplicationWillBeReviewedThis;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @applicationSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Application submitted'**
  String get applicationSubmitted;

  /// No description provided for @orderUpdated.
  ///
  /// In en, this message translates to:
  /// **'Order updated'**
  String get orderUpdated;

  /// No description provided for @couponUpdated.
  ///
  /// In en, this message translates to:
  /// **'Coupon updated'**
  String get couponUpdated;

  /// No description provided for @stockLedger.
  ///
  /// In en, this message translates to:
  /// **'Stock ledger'**
  String get stockLedger;

  /// No description provided for @coupons.
  ///
  /// In en, this message translates to:
  /// **'Coupons'**
  String get coupons;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @createYourFirstProductToStart.
  ///
  /// In en, this message translates to:
  /// **'Create your first product to start selling.'**
  String get createYourFirstProductToStart;

  /// No description provided for @createProduct.
  ///
  /// In en, this message translates to:
  /// **'Create product'**
  String get createProduct;

  /// No description provided for @ordersFromCustomersWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Orders from customers will appear here.'**
  String get ordersFromCustomersWillAppearHere;

  /// No description provided for @deleteProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete product?'**
  String get deleteProduct;

  /// No description provided for @thisProductWillBeRemovedFrom.
  ///
  /// In en, this message translates to:
  /// **'This product will be removed from your shop.'**
  String get thisProductWillBeRemovedFrom;

  /// No description provided for @shopVouchers.
  ///
  /// In en, this message translates to:
  /// **'Shop vouchers'**
  String get shopVouchers;

  /// No description provided for @createSellerFundedOffersAndControl.
  ///
  /// In en, this message translates to:
  /// **'Create seller-funded offers and control when customers can use them.'**
  String get createSellerFundedOffersAndControl;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @noCouponsYet.
  ///
  /// In en, this message translates to:
  /// **'No coupons yet'**
  String get noCouponsYet;

  /// No description provided for @createAShopVoucherToReward.
  ///
  /// In en, this message translates to:
  /// **'Create a shop voucher to reward customers.'**
  String get createAShopVoucherToReward;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activate;

  /// No description provided for @createShopVoucher.
  ///
  /// In en, this message translates to:
  /// **'Create shop voucher'**
  String get createShopVoucher;

  /// No description provided for @couponCode.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get couponCode;

  /// No description provided for @discountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get discountType;

  /// No description provided for @percent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get percent;

  /// No description provided for @fixedAmount.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount'**
  String get fixedAmount;

  /// No description provided for @discountPercent.
  ///
  /// In en, this message translates to:
  /// **'Discount percent'**
  String get discountPercent;

  /// No description provided for @discountAmountThb.
  ///
  /// In en, this message translates to:
  /// **'Discount amount (THB)'**
  String get discountAmountThb;

  /// No description provided for @minimumSpendThb.
  ///
  /// In en, this message translates to:
  /// **'Minimum spend (THB)'**
  String get minimumSpendThb;

  /// No description provided for @usageLimit.
  ///
  /// In en, this message translates to:
  /// **'Usage limit'**
  String get usageLimit;

  /// No description provided for @startProcessing.
  ///
  /// In en, this message translates to:
  /// **'Start processing'**
  String get startProcessing;

  /// No description provided for @addTrackingShip.
  ///
  /// In en, this message translates to:
  /// **'Add tracking & ship'**
  String get addTrackingShip;

  /// No description provided for @markDelivered.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get markDelivered;

  /// No description provided for @shippingDetails.
  ///
  /// In en, this message translates to:
  /// **'Shipping details'**
  String get shippingDetails;

  /// No description provided for @carrier.
  ///
  /// In en, this message translates to:
  /// **'Carrier'**
  String get carrier;

  /// No description provided for @trackingNumber.
  ///
  /// In en, this message translates to:
  /// **'Tracking number'**
  String get trackingNumber;

  /// No description provided for @shipOrder.
  ///
  /// In en, this message translates to:
  /// **'Ship order'**
  String get shipOrder;

  /// No description provided for @createProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Product'**
  String get createProductTitle;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit Product'**
  String get editProduct;

  /// No description provided for @editStorefront.
  ///
  /// In en, this message translates to:
  /// **'Edit storefront'**
  String get editStorefront;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @enterAProductName.
  ///
  /// In en, this message translates to:
  /// **'Enter a product name.'**
  String get enterAProductName;

  /// No description provided for @describeTheProductInAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Describe the product in at least 10 characters.'**
  String get describeTheProductInAtLeast;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @enterAPriceGreaterThan0.
  ///
  /// In en, this message translates to:
  /// **'Enter a price greater than 0.'**
  String get enterAPriceGreaterThan0;

  /// No description provided for @priceCannotBeOverMax.
  ///
  /// In en, this message translates to:
  /// **'Price cannot be over ฿1,000,000.'**
  String get priceCannotBeOverMax;

  /// No description provided for @stockQuantity.
  ///
  /// In en, this message translates to:
  /// **'Stock quantity'**
  String get stockQuantity;

  /// No description provided for @enterAvailableStock.
  ///
  /// In en, this message translates to:
  /// **'Enter available stock.'**
  String get enterAvailableStock;

  /// No description provided for @stockCannotBeOver99.
  ///
  /// In en, this message translates to:
  /// **'Stock cannot be over 99.'**
  String get stockCannotBeOver99;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @productImages.
  ///
  /// In en, this message translates to:
  /// **'Product images'**
  String get productImages;

  /// No description provided for @addAtLeastOneImage.
  ///
  /// In en, this message translates to:
  /// **'Add at least one image'**
  String get addAtLeastOneImage;

  /// No description provided for @chooseAProductPhotoFromYour.
  ///
  /// In en, this message translates to:
  /// **'Choose a product photo from your gallery or take one with the camera.'**
  String get chooseAProductPhotoFromYour;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @saveProduct.
  ///
  /// In en, this message translates to:
  /// **'Save product'**
  String get saveProduct;

  /// No description provided for @addAtLeastOneProductImage.
  ///
  /// In en, this message translates to:
  /// **'Add at least one product image.'**
  String get addAtLeastOneProductImage;

  /// No description provided for @unableToSaveProductPleaseCheck.
  ///
  /// In en, this message translates to:
  /// **'Unable to save product. Please check the product details.'**
  String get unableToSaveProductPleaseCheck;

  /// Order status label
  ///
  /// In en, this message translates to:
  /// **'{status, select, pending_payment{Awaiting payment} paid{Paid} processing{Processing} shipped{Shipped} delivered{Delivered} cancelled{Cancelled} refunded{Refunded} other{{status}}}'**
  String orderStatusName(String status);

  /// Payment status label
  ///
  /// In en, this message translates to:
  /// **'{status, select, pending{Payment pending} paid{Payment confirmed} failed{Payment failed} cancelled{Payment cancelled} refunded{Payment refunded} other{{status}}}'**
  String paymentStatusName(String status);

  /// Gender label
  ///
  /// In en, this message translates to:
  /// **'{gender, select, Female{Female} Male{Male} Other{Other} other{{gender}}}'**
  String genderName(String gender);

  /// Account role label
  ///
  /// In en, this message translates to:
  /// **'{role, select, customer{Customer} seller{Seller} admin{Admin} other{{role}}}'**
  String roleName(String role);

  /// Seller application status label
  ///
  /// In en, this message translates to:
  /// **'{status, select, approved{Approved} pending{Pending review} none{None} other{{status}}}'**
  String sellerStatusName(String status);

  /// No description provided for @navigateBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get navigateBack;

  /// No description provided for @loadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this right now'**
  String get loadFailedTitle;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @errorSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again to continue.'**
  String get errorSignInAgain;

  /// No description provided for @errorConnection.
  ///
  /// In en, this message translates to:
  /// **'Please check that the backend is running and your device has a connection.'**
  String get errorConnection;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @cameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to take a photo.'**
  String get cameraPermissionRequired;

  /// No description provided for @photoPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Photo permission is required to choose an image.'**
  String get photoPermissionRequired;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @createSupportTicket.
  ///
  /// In en, this message translates to:
  /// **'Create support ticket'**
  String get createSupportTicket;

  /// No description provided for @supportTopicOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get supportTopicOrder;

  /// No description provided for @supportTopicAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get supportTopicAccount;

  /// No description provided for @supportTopicOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get supportTopicOther;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sortMostRelevant.
  ///
  /// In en, this message translates to:
  /// **'Most relevant'**
  String get sortMostRelevant;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get sortTopRated;

  /// No description provided for @sortMostPopular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get sortMostPopular;

  /// No description provided for @anyPrice.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get anyPrice;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// No description provided for @sortPriceLowToHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceLowToHigh;

  /// No description provided for @sortPriceHighToLow.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortPriceHighToLow;

  /// No description provided for @priceUnder1000.
  ///
  /// In en, this message translates to:
  /// **'Under ฿1,000'**
  String get priceUnder1000;

  /// No description provided for @priceOver5000.
  ///
  /// In en, this message translates to:
  /// **'Over ฿5,000'**
  String get priceOver5000;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// Catalog paging summary under the product grid.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Page {page} of {totalPages} • 1 product} other{Page {page} of {totalPages} • {total} products}}'**
  String catalogPageSummary(int page, int totalPages, int total);

  /// No description provided for @submitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit request'**
  String get submitRequest;

  /// No description provided for @writeAReview.
  ///
  /// In en, this message translates to:
  /// **'Write a review'**
  String get writeAReview;

  /// No description provided for @viewShop.
  ///
  /// In en, this message translates to:
  /// **'View shop'**
  String get viewShop;

  /// No description provided for @verifiedPurchase.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verifiedPurchase;

  /// No description provided for @couponVisibilityEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get couponVisibilityEveryone;

  /// No description provided for @couponVisibilityCodeOnly.
  ///
  /// In en, this message translates to:
  /// **'Code only'**
  String get couponVisibilityCodeOnly;

  /// No description provided for @noPaidSalesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No paid sales in this period'**
  String get noPaidSalesInPeriod;

  /// No description provided for @noDailySalesYet.
  ///
  /// In en, this message translates to:
  /// **'No daily sales yet'**
  String get noDailySalesYet;

  /// No description provided for @addVariant.
  ///
  /// In en, this message translates to:
  /// **'Add variant'**
  String get addVariant;

  /// No description provided for @saveStorefront.
  ///
  /// In en, this message translates to:
  /// **'Save storefront'**
  String get saveStorefront;

  /// No description provided for @storefrontProfile.
  ///
  /// In en, this message translates to:
  /// **'Storefront profile'**
  String get storefrontProfile;

  /// No description provided for @sortBestselling.
  ///
  /// In en, this message translates to:
  /// **'Bestselling'**
  String get sortBestselling;

  /// No description provided for @shopPolicies.
  ///
  /// In en, this message translates to:
  /// **'Shop policies'**
  String get shopPolicies;

  /// No description provided for @returnsPolicy.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get returnsPolicy;

  /// No description provided for @reviewSignInToReview.
  ///
  /// In en, this message translates to:
  /// **'Sign in to review'**
  String get reviewSignInToReview;

  /// No description provided for @reviewCheckingPurchase.
  ///
  /// In en, this message translates to:
  /// **'Checking purchase'**
  String get reviewCheckingPurchase;

  /// No description provided for @reviewCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get reviewCheckAgain;

  /// No description provided for @reviewDeliveredOrdersOnly.
  ///
  /// In en, this message translates to:
  /// **'Delivered orders only'**
  String get reviewDeliveredOrdersOnly;

  /// No description provided for @reviewWriteReview.
  ///
  /// In en, this message translates to:
  /// **'Write review'**
  String get reviewWriteReview;

  /// No description provided for @reviewAccessSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in and we will verify that this product was delivered to you.'**
  String get reviewAccessSignedOut;

  /// No description provided for @reviewAccessChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your delivered orders before enabling reviews.'**
  String get reviewAccessChecking;

  /// No description provided for @reviewAccessFailed.
  ///
  /// In en, this message translates to:
  /// **'Review access could not be verified. The form stays locked until the check succeeds.'**
  String get reviewAccessFailed;

  /// No description provided for @reviewAccessEligible.
  ///
  /// In en, this message translates to:
  /// **'Your delivered purchase is verified.'**
  String get reviewAccessEligible;

  /// No description provided for @reviewAccessLocked.
  ///
  /// In en, this message translates to:
  /// **'You can review this product after an order containing it is marked delivered.'**
  String get reviewAccessLocked;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @loadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more. Check your connection and try again.'**
  String get loadMoreFailed;

  /// Number of products in an order.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// Units of one product sold in the period.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit sold} other{{count} units sold}}'**
  String unitsSoldCount(int count);

  /// Orders on one day of seller analytics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order} other{{count} orders}}'**
  String orderCount(int count);

  /// How many customers saved the product to a wishlist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved} other{{count} saved}}'**
  String savedCount(int count);

  /// Unique views of the product.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 view} other{{count} views}}'**
  String viewCount(int count);

  /// No description provided for @stockCount.
  ///
  /// In en, this message translates to:
  /// **'Stock {count}'**
  String stockCount(int count);

  /// Quantity of a product line in checkout and orders.
  ///
  /// In en, this message translates to:
  /// **'× {count}'**
  String lineQuantity(int count);

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// Shown on a product page instead of the quantity picker when stock is 0.
  ///
  /// In en, this message translates to:
  /// **'This item is sold out right now. Check back later or browse similar products.'**
  String get outOfStockHint;

  /// Button on a sold-out product that asks for a back-in-stock notification.
  ///
  /// In en, this message translates to:
  /// **'Notify me when it\'s back'**
  String get restockAlertNotifyMe;

  /// No description provided for @restockAlertSubscribed.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when it\'s back in stock.'**
  String get restockAlertSubscribed;

  /// Stops waiting for a back-in-stock notification.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get restockAlertCancel;

  /// No description provided for @restockAlertInStock.
  ///
  /// In en, this message translates to:
  /// **'This product is back in stock. You can buy it now.'**
  String get restockAlertInStock;

  /// No description provided for @productQuestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions & answers'**
  String get productQuestionsTitle;

  /// No description provided for @askAQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get askAQuestion;

  /// No description provided for @noProductQuestionsYet.
  ///
  /// In en, this message translates to:
  /// **'No questions yet. Ask the seller anything about this product.'**
  String get noProductQuestionsYet;

  /// No description provided for @questionAwaitingAnswer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the seller to answer'**
  String get questionAwaitingAnswer;

  /// No description provided for @sellerAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Seller\'s answer'**
  String get sellerAnswerLabel;

  /// No description provided for @questionAskedBy.
  ///
  /// In en, this message translates to:
  /// **'Asked by {name}'**
  String questionAskedBy(String name);

  /// No description provided for @questionFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get questionFieldLabel;

  /// No description provided for @questionFieldHint.
  ///
  /// In en, this message translates to:
  /// **'10 to 500 characters'**
  String get questionFieldHint;

  /// No description provided for @questionPosted.
  ///
  /// In en, this message translates to:
  /// **'Question posted. The seller will be notified.'**
  String get questionPosted;

  /// No description provided for @answerQuestion.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get answerQuestion;

  /// No description provided for @editAnswer.
  ///
  /// In en, this message translates to:
  /// **'Edit answer'**
  String get editAnswer;

  /// No description provided for @answerFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get answerFieldLabel;

  /// No description provided for @answerSaved.
  ///
  /// In en, this message translates to:
  /// **'Answer saved. The shopper will be notified.'**
  String get answerSaved;

  /// No description provided for @sellerQuestionsTab.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get sellerQuestionsTab;

  /// No description provided for @noSellerQuestions.
  ///
  /// In en, this message translates to:
  /// **'No questions from shoppers yet.'**
  String get noSellerQuestions;

  /// No description provided for @questionInvalidLength.
  ///
  /// In en, this message translates to:
  /// **'Questions need 10 to 500 characters and answers 2 to 1,000.'**
  String get questionInvalidLength;

  /// No description provided for @ownProductQuestion.
  ///
  /// In en, this message translates to:
  /// **'You can\'t ask about your own product.'**
  String get ownProductQuestion;

  /// No description provided for @tooManyOpenQuestions.
  ///
  /// In en, this message translates to:
  /// **'Wait for the seller to answer your earlier questions on this product.'**
  String get tooManyOpenQuestions;

  /// Button on a paid order that downloads its PDF receipt.
  ///
  /// In en, this message translates to:
  /// **'Download receipt'**
  String get downloadReceipt;

  /// No description provided for @receiptUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A receipt is available once the order is paid.'**
  String get receiptUnavailable;

  /// No description provided for @adminSupportTab.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get adminSupportTab;

  /// No description provided for @adminRefundsTab.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get adminRefundsTab;

  /// No description provided for @adminQuestionsTab.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get adminQuestionsTab;

  /// No description provided for @adminFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get adminFilterAll;

  /// No description provided for @ticketStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get ticketStatusOpen;

  /// No description provided for @ticketStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get ticketStatusInProgress;

  /// No description provided for @ticketStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get ticketStatusResolved;

  /// No description provided for @ticketStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get ticketStatusClosed;

  /// No description provided for @ticketPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get ticketPriorityLow;

  /// No description provided for @ticketPriorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get ticketPriorityNormal;

  /// No description provided for @ticketPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get ticketPriorityHigh;

  /// No description provided for @ticketPriorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get ticketPriorityUrgent;

  /// No description provided for @ticketStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get ticketStatusLabel;

  /// No description provided for @ticketPriorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get ticketPriorityLabel;

  /// No description provided for @supportAuthorCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get supportAuthorCustomer;

  /// No description provided for @supportAuthorSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get supportAuthorSupport;

  /// No description provided for @adminReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Reply to the customer'**
  String get adminReplyHint;

  /// No description provided for @adminReplyRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a reply first.'**
  String get adminReplyRequired;

  /// No description provided for @adminSendReply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get adminSendReply;

  /// No description provided for @adminSaveTicket.
  ///
  /// In en, this message translates to:
  /// **'Save status'**
  String get adminSaveTicket;

  /// No description provided for @noAdminSupportTickets.
  ///
  /// In en, this message translates to:
  /// **'No support tickets match.'**
  String get noAdminSupportTickets;

  /// No description provided for @adminReplySent.
  ///
  /// In en, this message translates to:
  /// **'Reply sent.'**
  String get adminReplySent;

  /// No description provided for @adminTicketSaved.
  ///
  /// In en, this message translates to:
  /// **'Ticket updated.'**
  String get adminTicketSaved;

  /// Refund request card heading.
  ///
  /// In en, this message translates to:
  /// **'Order {orderId}'**
  String adminRefundOrder(String orderId);

  /// Refund risk score out of 100.
  ///
  /// In en, this message translates to:
  /// **'Risk {score}'**
  String adminRefundRisk(int score);

  /// Payment provider refund status.
  ///
  /// In en, this message translates to:
  /// **'Provider status: {status}'**
  String adminRefundProvider(String status);

  /// No description provided for @adminRefundNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note to the customer'**
  String get adminRefundNoteLabel;

  /// No description provided for @adminApproveRefund.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApproveRefund;

  /// No description provided for @adminRejectRefund.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminRejectRefund;

  /// No description provided for @adminRecheckRefund.
  ///
  /// In en, this message translates to:
  /// **'Recheck provider'**
  String get adminRecheckRefund;

  /// No description provided for @adminRecheckNote.
  ///
  /// In en, this message translates to:
  /// **'Recheck only reads the provider\'s refund. It never refunds twice.'**
  String get adminRecheckNote;

  /// No description provided for @adminApproveRefundTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve this refund?'**
  String get adminApproveRefundTitle;

  /// Confirmation before approving a refund.
  ///
  /// In en, this message translates to:
  /// **'The payment provider will refund {amount} to the customer.'**
  String adminApproveRefundMessage(String amount);

  /// No description provided for @adminRejectRefundTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject this refund?'**
  String get adminRejectRefundTitle;

  /// No description provided for @adminRejectRefundMessage.
  ///
  /// In en, this message translates to:
  /// **'The customer sees your note.'**
  String get adminRejectRefundMessage;

  /// No description provided for @noAdminRefunds.
  ///
  /// In en, this message translates to:
  /// **'No refund requests match.'**
  String get noAdminRefunds;

  /// No description provided for @adminRefundApproved.
  ///
  /// In en, this message translates to:
  /// **'Refund approved. The provider is processing it.'**
  String get adminRefundApproved;

  /// No description provided for @adminRefundRejected.
  ///
  /// In en, this message translates to:
  /// **'Refund rejected.'**
  String get adminRefundRejected;

  /// No description provided for @adminRefundRecheckScheduled.
  ///
  /// In en, this message translates to:
  /// **'Provider recheck scheduled.'**
  String get adminRefundRecheckScheduled;

  /// No description provided for @noAdminQuestions.
  ///
  /// In en, this message translates to:
  /// **'No product questions match.'**
  String get noAdminQuestions;

  /// No description provided for @adminRemoveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get adminRemoveQuestion;

  /// No description provided for @adminRemoveQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this question?'**
  String get adminRemoveQuestionTitle;

  /// No description provided for @adminRemoveQuestionMessage.
  ///
  /// In en, this message translates to:
  /// **'It disappears from the product page. The asker is told the reason; the removal is recorded in the audit log.'**
  String get adminRemoveQuestionMessage;

  /// No description provided for @adminQuestionRemoved.
  ///
  /// In en, this message translates to:
  /// **'Question removed.'**
  String get adminQuestionRemoved;

  /// No description provided for @noAdminFlashSales.
  ///
  /// In en, this message translates to:
  /// **'No flash sales match.'**
  String get noAdminFlashSales;

  /// No description provided for @adminCancelFlashSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this flash sale?'**
  String get adminCancelFlashSaleTitle;

  /// No description provided for @adminCancelFlashSaleMessage.
  ///
  /// In en, this message translates to:
  /// **'The product goes back to its regular price. The cancellation is recorded in the audit log.'**
  String get adminCancelFlashSaleMessage;

  /// No description provided for @adminKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get adminKeepIt;

  /// No description provided for @sellerPayoutsTab.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get sellerPayoutsTab;

  /// No description provided for @payoutPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get payoutPending;

  /// No description provided for @payoutAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get payoutAvailable;

  /// No description provided for @payoutPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get payoutPaidOut;

  /// Negative available balance.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}: a refund reversed a sale already paid out. It comes off your next payout.'**
  String payoutOwed(String amount);

  /// Payout terms line.
  ///
  /// In en, this message translates to:
  /// **'{percent}% commission on items · paid out {days} days after delivery'**
  String payoutTerms(String percent, int days);

  /// No description provided for @payoutAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Payout account'**
  String get payoutAccountTitle;

  /// No description provided for @payoutAccountMissing.
  ///
  /// In en, this message translates to:
  /// **'Add the bank account the marketplace pays you into.'**
  String get payoutAccountMissing;

  /// No description provided for @payoutAccountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get payoutAccountAdd;

  /// No description provided for @payoutAccountChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get payoutAccountChange;

  /// No description provided for @payoutBankName.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get payoutBankName;

  /// No description provided for @payoutAccountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get payoutAccountName;

  /// No description provided for @payoutAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get payoutAccountNumber;

  /// No description provided for @payoutAccountSaved.
  ///
  /// In en, this message translates to:
  /// **'Payout account saved.'**
  String get payoutAccountSaved;

  /// No description provided for @payoutNameRule.
  ///
  /// In en, this message translates to:
  /// **'Enter 2–80 characters'**
  String get payoutNameRule;

  /// No description provided for @payoutNumberRule.
  ///
  /// In en, this message translates to:
  /// **'Enter 6–20 digits'**
  String get payoutNumberRule;

  /// No description provided for @invalidPayoutAccount.
  ///
  /// In en, this message translates to:
  /// **'Check the account: bank and account name need 2–80 characters, the number 6–20 digits.'**
  String get invalidPayoutAccount;

  /// No description provided for @payoutLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get payoutLedgerTitle;

  /// No description provided for @noPayoutActivity.
  ///
  /// In en, this message translates to:
  /// **'Delivered orders appear here with their commission.'**
  String get noPayoutActivity;

  /// Ledger line for a delivered order.
  ///
  /// In en, this message translates to:
  /// **'Sale · order {order}'**
  String ledgerSale(String order);

  /// Ledger line for a refunded order.
  ///
  /// In en, this message translates to:
  /// **'Refund · order {order}'**
  String ledgerReversal(String order);

  /// Ledger line for a payout with its transfer reference.
  ///
  /// In en, this message translates to:
  /// **'Payout · {reference}'**
  String ledgerPayout(String reference);

  /// Sale breakdown.
  ///
  /// In en, this message translates to:
  /// **'Items {items} · commission {commission} · shipping {shipping}'**
  String ledgerBreakdown(String items, String commission, String shipping);

  /// When a pending sale can be paid out.
  ///
  /// In en, this message translates to:
  /// **'Available {date}'**
  String ledgerAvailableOn(String date);

  /// No description provided for @flashSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Flash sale'**
  String get flashSaleTitle;

  /// Countdown to the end of a flash sale.
  ///
  /// In en, this message translates to:
  /// **'Ends in {time}'**
  String flashSaleEndsIn(String time);

  /// No description provided for @flashSaleEnded.
  ///
  /// In en, this message translates to:
  /// **'Flash sale ended'**
  String get flashSaleEnded;

  /// Countdown longer than a day: days, then hours:minutes:seconds.
  ///
  /// In en, this message translates to:
  /// **'{days}d {clock}'**
  String flashSaleDaysClock(int days, String clock);

  /// Flash sale units still on sale.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 left at this price} other{{count} left at this price}}'**
  String flashSaleUnitsLeft(int count);

  /// Flash sale units one customer may buy.
  ///
  /// In en, this message translates to:
  /// **'Limit {count} per customer'**
  String flashSalePerCustomer(int count);

  /// Screen-reader label for a struck-through price.
  ///
  /// In en, this message translates to:
  /// **'Regular price {price}'**
  String flashSaleRegularPrice(String price);

  /// Home rail heading with the soonest end.
  ///
  /// In en, this message translates to:
  /// **'Flash sale ends in {time}'**
  String flashSaleSeeAll(String time);

  /// No description provided for @sellerFlashSalesTab.
  ///
  /// In en, this message translates to:
  /// **'Flash sales'**
  String get sellerFlashSalesTab;

  /// No description provided for @noSellerFlashSales.
  ///
  /// In en, this message translates to:
  /// **'No flash sales yet. Start one to sell a few units at a discount for a limited time.'**
  String get noSellerFlashSales;

  /// No description provided for @newFlashSale.
  ///
  /// In en, this message translates to:
  /// **'New flash sale'**
  String get newFlashSale;

  /// No description provided for @flashSaleProductLabel.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get flashSaleProductLabel;

  /// No description provided for @flashSaleDiscountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount (%)'**
  String get flashSaleDiscountLabel;

  /// No description provided for @flashSaleUnitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Units at the sale price'**
  String get flashSaleUnitsLabel;

  /// No description provided for @flashSalePerCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Limit per customer'**
  String get flashSalePerCustomerLabel;

  /// No description provided for @flashSaleStartNow.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get flashSaleStartNow;

  /// No description provided for @flashSaleStartLater.
  ///
  /// In en, this message translates to:
  /// **'Start later'**
  String get flashSaleStartLater;

  /// Chosen start of a flash sale.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String flashSaleStartsAt(String time);

  /// No description provided for @flashSaleDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Runs for'**
  String get flashSaleDurationLabel;

  /// Flash sale length.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String flashSaleHours(int count);

  /// Flash sale length.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String flashSaleDays(int count);

  /// Whole number outside the allowed range.
  ///
  /// In en, this message translates to:
  /// **'Enter {min}–{max}'**
  String flashSaleNumberRange(int min, int max);

  /// No description provided for @flashSaleNoProducts.
  ///
  /// In en, this message translates to:
  /// **'Add a product before starting a flash sale.'**
  String get flashSaleNoProducts;

  /// No description provided for @scheduleFlashSale.
  ///
  /// In en, this message translates to:
  /// **'Save flash sale'**
  String get scheduleFlashSale;

  /// No description provided for @cancelFlashSale.
  ///
  /// In en, this message translates to:
  /// **'Cancel sale'**
  String get cancelFlashSale;

  /// No description provided for @flashSaleSaved.
  ///
  /// In en, this message translates to:
  /// **'Flash sale saved.'**
  String get flashSaleSaved;

  /// No description provided for @flashSaleCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Flash sale cancelled.'**
  String get flashSaleCancelledMessage;

  /// Flash sale units sold.
  ///
  /// In en, this message translates to:
  /// **'{sold} of {total} sold'**
  String flashSaleSold(int sold, int total);

  /// No description provided for @flashSaleStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get flashSaleStatusScheduled;

  /// No description provided for @flashSaleStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get flashSaleStatusActive;

  /// No description provided for @flashSaleStatusSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get flashSaleStatusSoldOut;

  /// No description provided for @flashSaleStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get flashSaleStatusEnded;

  /// No description provided for @flashSaleStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get flashSaleStatusCancelled;

  /// No description provided for @flashSaleLimit.
  ///
  /// In en, this message translates to:
  /// **'You can\'t buy that many at the flash sale price. Lower the quantity.'**
  String get flashSaleLimit;

  /// No description provided for @flashSaleOverlap.
  ///
  /// In en, this message translates to:
  /// **'This product already has a flash sale at that time.'**
  String get flashSaleOverlap;

  /// No description provided for @invalidFlashSale.
  ///
  /// In en, this message translates to:
  /// **'Check the sale: 5–90% off, 15 minutes to 7 days, starting within 30 days, at most 10 per customer.'**
  String get invalidFlashSale;

  /// No description provided for @flashSaleClosed.
  ///
  /// In en, this message translates to:
  /// **'This flash sale has already ended or been cancelled.'**
  String get flashSaleClosed;

  /// Seller product list: customers who asked to hear when this sold-out product is back.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer waiting} other{{count} customers waiting}}'**
  String restockWaitingCount(int count);

  /// Screen-reader label for skeleton placeholders.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingContent;

  /// Seller dashboard tab.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @revenue30Days.
  ///
  /// In en, this message translates to:
  /// **'30-day revenue'**
  String get revenue30Days;

  /// No description provided for @paidOrders.
  ///
  /// In en, this message translates to:
  /// **'Paid orders'**
  String get paidOrders;

  /// No description provided for @unitsSold.
  ///
  /// In en, this message translates to:
  /// **'Units sold'**
  String get unitsSold;

  /// No description provided for @averageOrder.
  ///
  /// In en, this message translates to:
  /// **'Average order'**
  String get averageOrder;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// No description provided for @topProducts.
  ///
  /// In en, this message translates to:
  /// **'Top products'**
  String get topProducts;

  /// No description provided for @dailyPerformance.
  ///
  /// In en, this message translates to:
  /// **'Daily performance'**
  String get dailyPerformance;

  /// No description provided for @promotionDiscount.
  ///
  /// In en, this message translates to:
  /// **'Promotion discount'**
  String get promotionDiscount;

  /// Discount row naming the coupon code.
  ///
  /// In en, this message translates to:
  /// **'Promotion ({code})'**
  String promotionWithCode(String code);

  /// No description provided for @pushSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Push notification preferences'**
  String get pushSettingsTitle;

  /// No description provided for @pushSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which alerts reach this device. Your in-app inbox always receives every update.'**
  String get pushSettingsSubtitle;

  /// No description provided for @pushSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Notification preferences saved.'**
  String get pushSettingsSaved;

  /// No description provided for @pushSettingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notification preferences.'**
  String get pushSettingsLoadFailed;

  /// No description provided for @pushCategoryOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders, refunds & support'**
  String get pushCategoryOrdersTitle;

  /// No description provided for @pushCategoryOrdersBody.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmations, shipping updates, refund decisions and support replies.'**
  String get pushCategoryOrdersBody;

  /// No description provided for @pushCategoryStockAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock alerts'**
  String get pushCategoryStockAlertsTitle;

  /// No description provided for @pushCategoryStockAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'When a sold-out product you subscribed to is available again, and for sellers when a product runs low.'**
  String get pushCategoryStockAlertsBody;

  /// No description provided for @pushCategoryQuestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions & chats'**
  String get pushCategoryQuestionsTitle;

  /// No description provided for @pushCategoryQuestionsBody.
  ///
  /// In en, this message translates to:
  /// **'Answers to your questions, new customer questions for sellers, and chat messages.'**
  String get pushCategoryQuestionsBody;

  /// No description provided for @pushCategoryShopsTitle.
  ///
  /// In en, this message translates to:
  /// **'Followed shops'**
  String get pushCategoryShopsTitle;

  /// No description provided for @pushCategoryShopsBody.
  ///
  /// In en, this message translates to:
  /// **'New products, vouchers and rewards from shops you follow.'**
  String get pushCategoryShopsBody;

  /// No description provided for @pushOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get pushOpenAction;

  /// No description provided for @reviewRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get reviewRatingLabel;

  /// Rating choice in the review form.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String reviewStars(int count);

  /// No description provided for @reviewTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get reviewTitleLabel;

  /// No description provided for @reviewBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewBodyLabel;

  /// No description provided for @reviewTitleRule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 3 characters.'**
  String get reviewTitleRule;

  /// No description provided for @reviewBodyRule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters.'**
  String get reviewBodyRule;

  /// No description provided for @reviewAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get reviewAddPhoto;

  /// Hint under the review photo picker.
  ///
  /// In en, this message translates to:
  /// **'Add up to {max} photos of what you received.'**
  String reviewPhotosHint(int max);

  /// No description provided for @reviewRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get reviewRemovePhoto;

  /// No description provided for @reviewPhotoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo…'**
  String get reviewPhotoUploading;

  /// Accessibility label and viewer counter for a review photo.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {count}'**
  String reviewPhotoLabel(int index, int count);

  /// No description provided for @invalidReviewPhoto.
  ///
  /// In en, this message translates to:
  /// **'These photos can\'t be attached. Remove them and upload again.'**
  String get invalidReviewPhoto;

  /// No description provided for @pushCategoryWishlistDealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist deals'**
  String get pushCategoryWishlistDealsTitle;

  /// No description provided for @pushCategoryWishlistDealsBody.
  ///
  /// In en, this message translates to:
  /// **'Price drops of 5% or more and flash sales on products in your wishlist.'**
  String get pushCategoryWishlistDealsBody;

  /// No description provided for @reportContent.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportContent;

  /// No description provided for @reportReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this review'**
  String get reportReviewTitle;

  /// No description provided for @reportQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this question'**
  String get reportQuestionTitle;

  /// No description provided for @reportIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what\'s wrong. Our team checks every report; the content stays visible until they decide.'**
  String get reportIntro;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or advertising'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or abusive'**
  String get reportReasonOffensive;

  /// No description provided for @reportReasonOffTopic.
  ///
  /// In en, this message translates to:
  /// **'Not about this product'**
  String get reportReasonOffTopic;

  /// No description provided for @reportReasonPersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get reportReasonPersonalInfo;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportReasonOther;

  /// No description provided for @reportNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get reportNoteLabel;

  /// No description provided for @reportNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem in at least 10 characters.'**
  String get reportNoteRequired;

  /// No description provided for @reportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSubmit;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Our team will review it.'**
  String get reportSent;

  /// No description provided for @reportOwnContent.
  ///
  /// In en, this message translates to:
  /// **'You can\'t report your own review or question.'**
  String get reportOwnContent;

  /// No description provided for @reportAlreadySent.
  ///
  /// In en, this message translates to:
  /// **'You already reported this.'**
  String get reportAlreadySent;

  /// No description provided for @reportInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason and keep the details under 500 characters.'**
  String get reportInvalid;

  /// No description provided for @adminReportsTab.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get adminReportsTab;

  /// No description provided for @adminReportStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get adminReportStatusOpen;

  /// No description provided for @adminReportStatusDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get adminReportStatusDismissed;

  /// No description provided for @adminReportStatusActioned.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get adminReportStatusActioned;

  /// No description provided for @noAdminReports.
  ///
  /// In en, this message translates to:
  /// **'No reports here.'**
  String get noAdminReports;

  /// No description provided for @adminReportedReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get adminReportedReview;

  /// No description provided for @adminReportedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get adminReportedQuestion;

  /// How many users reported an item.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 report} other{{count} reports}}'**
  String adminReportCount(int count);

  /// No description provided for @adminReportContentMissing.
  ///
  /// In en, this message translates to:
  /// **'Already removed.'**
  String get adminReportContentMissing;

  /// No description provided for @adminDismissReports.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get adminDismissReports;

  /// No description provided for @adminReportsDismissed.
  ///
  /// In en, this message translates to:
  /// **'Reports dismissed; the content stays.'**
  String get adminReportsDismissed;

  /// No description provided for @adminRemoveReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this review?'**
  String get adminRemoveReviewTitle;

  /// No description provided for @adminRemoveReviewMessage.
  ///
  /// In en, this message translates to:
  /// **'It disappears from the product page and the rating is recalculated. The author is told the reason; the removal is audited.'**
  String get adminRemoveReviewMessage;

  /// No description provided for @adminRemoveReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason told to the author'**
  String get adminRemoveReasonLabel;

  /// No description provided for @adminRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get adminRemovePhoto;

  /// No description provided for @adminRemovePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo?'**
  String get adminRemovePhotoTitle;

  /// No description provided for @adminRemovePhotoMessage.
  ///
  /// In en, this message translates to:
  /// **'The review stays without this photo. The author is told the reason; the removal is audited.'**
  String get adminRemovePhotoMessage;

  /// No description provided for @adminReviewRemoved.
  ///
  /// In en, this message translates to:
  /// **'Review removed.'**
  String get adminReviewRemoved;

  /// No description provided for @adminReviewPhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Photo removed.'**
  String get adminReviewPhotoRemoved;

  /// No description provided for @contentRemovedReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your review was removed'**
  String get contentRemovedReviewTitle;

  /// No description provided for @contentRemovedPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'A photo was removed from your review'**
  String get contentRemovedPhotoTitle;

  /// No description provided for @contentRemovedQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your question was removed'**
  String get contentRemovedQuestionTitle;

  /// Body of the notification an author gets when an admin removes their content.
  ///
  /// In en, this message translates to:
  /// **'Removed for: {reason}. Tap to open the product.'**
  String contentRemovedBody(String reason);

  /// Who wrote a reported review.
  ///
  /// In en, this message translates to:
  /// **'By {name}'**
  String adminReviewBy(String name);

  /// Bottom navigation tab label; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHomeTab;

  /// Bottom navigation tab label for saved products and followed shops; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get navWishlistTab;

  /// Bottom navigation tab label; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get navCartTab;

  /// Bottom navigation tab label for notifications; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navNotificationsTab;

  /// Bottom navigation tab label for the profile and account hub; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccountTab;

  /// Screen reader text for the Alerts tab badge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread notification} other{{count} unread notifications}}'**
  String navUnreadNotifications(int count);

  /// Heading of the account hub group with orders, refunds and support.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get accountShoppingSection;

  /// No description provided for @followingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No followed shops'**
  String get followingEmptyTitle;

  /// No description provided for @followingEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Follow sellers to find their products and vouchers here.'**
  String get followingEmptyMessage;

  /// No description provided for @followingFollowerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 follower} other{{count} followers}}'**
  String followingFollowerCount(int count);

  /// Accessibility label of the switch when alerts are on.
  ///
  /// In en, this message translates to:
  /// **'Disable alerts from {shop}'**
  String followingAlertsOn(String shop);

  /// Accessibility label of the switch when alerts are off.
  ///
  /// In en, this message translates to:
  /// **'Enable alerts from {shop}'**
  String followingAlertsOff(String shop);

  /// No description provided for @shopLogoLabel.
  ///
  /// In en, this message translates to:
  /// **'{shop} logo'**
  String shopLogoLabel(String shop);

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @shopChatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop chats'**
  String get shopChatsTitle;

  /// No description provided for @orderChangeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get orderChangeAddress;

  /// No description provided for @orderAddressChanged.
  ///
  /// In en, this message translates to:
  /// **'The order goes to the new address.'**
  String get orderAddressChanged;

  /// No description provided for @orderAddressChangeClosed.
  ///
  /// In en, this message translates to:
  /// **'The shop is already preparing this order, so its address can no longer be changed.'**
  String get orderAddressChangeClosed;

  /// No description provided for @addressChangedNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery address changed'**
  String get addressChangedNoticeTitle;

  /// No description provided for @addressChangedNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'The customer changed the address of order #{order}. Check it before you pack.'**
  String addressChangedNoticeBody(String order);

  /// No description provided for @compareAdd.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compareAdd;

  /// No description provided for @compareOpen.
  ///
  /// In en, this message translates to:
  /// **'Compare {count, plural, =1{1 product} other{{count} products}}'**
  String compareOpen(int count);

  /// No description provided for @compareFull.
  ///
  /// In en, this message translates to:
  /// **'You can compare {max} products at a time. Take one out first.'**
  String compareFull(int max);

  /// No description provided for @compareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare products'**
  String get compareTitle;

  /// No description provided for @compareClear.
  ///
  /// In en, this message translates to:
  /// **'Take out all products'**
  String get compareClear;

  /// No description provided for @compareRemove.
  ///
  /// In en, this message translates to:
  /// **'Take {product} out of the comparison'**
  String compareRemove(String product);

  /// No description provided for @compareEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to compare yet'**
  String get compareEmptyTitle;

  /// No description provided for @compareEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a product and tap Compare to place it here.'**
  String get compareEmptyBody;

  /// No description provided for @compareNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Could not be loaded'**
  String get compareNotLoaded;

  /// No description provided for @compareRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get compareRating;

  /// No description provided for @compareNoRating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get compareNoRating;

  /// No description provided for @compareStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get compareStock;

  /// No description provided for @compareOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get compareOptions;

  /// No description provided for @compareShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get compareShop;

  /// No description provided for @shipOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Ship many orders'**
  String get shipOrdersTitle;

  /// No description provided for @shipOrdersHelp.
  ///
  /// In en, this message translates to:
  /// **'Download the orders that wait for a parcel, fill in the carrier and tracking_number columns, save as CSV and choose the file. Lines you leave empty stay as they are. Keep tracking numbers as text, or a spreadsheet rounds long ones.'**
  String get shipOrdersHelp;

  /// No description provided for @shipOrdersDownload.
  ///
  /// In en, this message translates to:
  /// **'Download orders to ship'**
  String get shipOrdersDownload;

  /// No description provided for @shipOrdersTypeHelp.
  ///
  /// In en, this message translates to:
  /// **'Or type the numbers here: one carrier, and a tracking number for each order you ship now.'**
  String get shipOrdersTypeHelp;

  /// No description provided for @shipOrdersCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Enter carrier and numbers} =1{Check 1 parcel} other{Check {count} parcels}}'**
  String shipOrdersCheck(int count);

  /// No description provided for @shipOrdersConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Ship 1 order} other{Ship {count} orders}}'**
  String shipOrdersConfirm(int count);

  /// No description provided for @shipOrdersReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No order can be shipped} =1{1 order ready, not shipped yet} other{{count} orders ready, not shipped yet}}'**
  String shipOrdersReady(int count);

  /// No description provided for @shipOrdersDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No order was shipped} =1{1 order shipped} other{{count} orders shipped}}'**
  String shipOrdersDone(int count);

  /// No description provided for @shipOrdersRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order has a problem and stays as it is.} other{{count} orders have a problem and stay as they are.}}'**
  String shipOrdersRefused(int count);

  /// No description provided for @shipOrdersBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the list'**
  String get shipOrdersBack;

  /// No description provided for @shipOrdersNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to ship'**
  String get shipOrdersNoneTitle;

  /// No description provided for @shipOrdersNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Paid orders that wait for a parcel appear here.'**
  String get shipOrdersNoneBody;

  /// No description provided for @shipOrdersUnknown.
  ///
  /// In en, this message translates to:
  /// **'Your shop has no order with this number'**
  String get shipOrdersUnknown;

  /// No description provided for @shipOrdersNotWaiting.
  ///
  /// In en, this message translates to:
  /// **'This order does not wait for a parcel: it is unpaid, closed or already shipped'**
  String get shipOrdersNotWaiting;

  /// No description provided for @shipOrdersDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This order is in the list twice'**
  String get shipOrdersDuplicate;

  /// No description provided for @shipOrdersRounded.
  ///
  /// In en, this message translates to:
  /// **'The spreadsheet rounded this number. Format the column as text and enter it again'**
  String get shipOrdersRounded;

  /// No description provided for @shipOrdersRequired.
  ///
  /// In en, this message translates to:
  /// **'{column} is missing'**
  String shipOrdersRequired(String column);

  /// No description provided for @shipOrdersTooLong.
  ///
  /// In en, this message translates to:
  /// **'{column} is longer than 100 characters'**
  String shipOrdersTooLong(String column);

  /// No description provided for @quantityDiscountOffer.
  ///
  /// In en, this message translates to:
  /// **'Buy {count} or more of the same option: {percent}% off, {price} each'**
  String quantityDiscountOffer(int count, int percent, String price);

  /// No description provided for @quantityDiscountApplied.
  ///
  /// In en, this message translates to:
  /// **'Quantity discount {percent}%'**
  String quantityDiscountApplied(int percent);

  /// No description provided for @quantityDiscountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add quantity discount'**
  String get quantityDiscountAdd;

  /// No description provided for @quantityDiscountAt.
  ///
  /// In en, this message translates to:
  /// **'Buy {count}, save {percent}%'**
  String quantityDiscountAt(int count, int percent);

  /// No description provided for @quantityDiscountTitle.
  ///
  /// In en, this message translates to:
  /// **'Quantity discount'**
  String get quantityDiscountTitle;

  /// No description provided for @quantityDiscountHelp.
  ///
  /// In en, this message translates to:
  /// **'Customers who buy enough of {product} pay less for every unit. Each option counts on its own. A flash sale replaces the discount while it runs.'**
  String quantityDiscountHelp(String product);

  /// No description provided for @quantityDiscountUnits.
  ///
  /// In en, this message translates to:
  /// **'From how many units'**
  String get quantityDiscountUnits;

  /// No description provided for @quantityDiscountUnitsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 2 to 100'**
  String get quantityDiscountUnitsInvalid;

  /// No description provided for @quantityDiscountPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent off'**
  String get quantityDiscountPercent;

  /// No description provided for @quantityDiscountPercentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 90'**
  String get quantityDiscountPercentInvalid;

  /// No description provided for @quantityDiscountOff.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get quantityDiscountOff;

  /// No description provided for @quantityDiscountSaved.
  ///
  /// In en, this message translates to:
  /// **'Quantity discount updated'**
  String get quantityDiscountSaved;

  /// No description provided for @shopNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop news'**
  String get shopNewsTitle;

  /// No description provided for @shopNewsHint.
  ///
  /// In en, this message translates to:
  /// **'Tell your followers something new'**
  String get shopNewsHint;

  /// No description provided for @shopNewsIntro.
  ///
  /// In en, this message translates to:
  /// **'Your followers get a notification, and the message appears on your shop page. You can send 2 messages in 7 days.'**
  String get shopNewsIntro;

  /// No description provided for @shopNewsText.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get shopNewsText;

  /// No description provided for @shopNewsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write 5 to 300 characters'**
  String get shopNewsInvalid;

  /// No description provided for @shopNewsLimitError.
  ///
  /// In en, this message translates to:
  /// **'You already sent 2 messages in the last 7 days.'**
  String get shopNewsLimitError;

  /// No description provided for @shopNewsProduct.
  ///
  /// In en, this message translates to:
  /// **'Product (optional)'**
  String get shopNewsProduct;

  /// No description provided for @shopNewsNoProduct.
  ///
  /// In en, this message translates to:
  /// **'No product'**
  String get shopNewsNoProduct;

  /// No description provided for @shopNewsSend.
  ///
  /// In en, this message translates to:
  /// **'Send to followers'**
  String get shopNewsSend;

  /// No description provided for @shopNewsSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. Your followers get it in a moment.'**
  String get shopNewsSent;

  /// No description provided for @shopNewsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this message?'**
  String get shopNewsRemoveTitle;

  /// No description provided for @shopNewsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears from your shop page and from your followers\' notifications. It still counts towards the 2 messages in 7 days.'**
  String get shopNewsRemoveBody;

  /// No description provided for @shopNewsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Message removed'**
  String get shopNewsRemoved;

  /// No description provided for @shopNewsSection.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get shopNewsSection;

  /// No description provided for @shopNewsSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'News from shops'**
  String get shopNewsSwitchTitle;

  /// No description provided for @shopNewsSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'Messages from the shops you follow, at most two a week each'**
  String get shopNewsSwitchBody;

  /// No description provided for @reportShopNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this message'**
  String get reportShopNewsTitle;

  /// No description provided for @contentRemovedNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your message to followers was removed'**
  String get contentRemovedNewsTitle;

  /// No description provided for @adminReportedShopNews.
  ///
  /// In en, this message translates to:
  /// **'Shop news'**
  String get adminReportedShopNews;

  /// No description provided for @adminRemoveShopNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this shop message?'**
  String get adminRemoveShopNewsTitle;

  /// No description provided for @adminRemoveShopNewsMessage.
  ///
  /// In en, this message translates to:
  /// **'It disappears from the shop page and the followers\' notifications. The shop is told the reason, and the removal is recorded in the audit log.'**
  String get adminRemoveShopNewsMessage;

  /// No description provided for @adminShopNewsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Shop message removed'**
  String get adminShopNewsRemoved;

  /// No description provided for @shopNewsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You sent all messages for these 7 days} =1{You can send 1 more message in these 7 days} other{You can send {count} more messages in these 7 days}}'**
  String shopNewsLeft(int count);

  /// No description provided for @shopNewsNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'News from {shop}'**
  String shopNewsNoticeTitle(String shop);

  /// No description provided for @chatWithShop.
  ///
  /// In en, this message translates to:
  /// **'Chat with shop'**
  String get chatWithShop;

  /// No description provided for @chatMessageShop.
  ///
  /// In en, this message translates to:
  /// **'Message {shop}'**
  String chatMessageShop(String shop);

  /// No description provided for @chatMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatMessageLabel;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about stock, sizes or delivery'**
  String get chatMessageHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get chatsEmptyTitle;

  /// No description provided for @chatsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Message a shop from any product page.'**
  String get chatsEmptyBody;

  /// No description provided for @shopChatsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Messages from your customers appear here.'**
  String get shopChatsEmptyBody;

  /// No description provided for @chatLoadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get chatLoadEarlier;

  /// No description provided for @chatAboutProduct.
  ///
  /// In en, this message translates to:
  /// **'About a product'**
  String get chatAboutProduct;

  /// No description provided for @chatThreadEmpty.
  ///
  /// In en, this message translates to:
  /// **'Say hello to start the conversation.'**
  String get chatThreadEmpty;

  /// No description provided for @chatNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'New message from {name}'**
  String chatNotificationTitle(String name);

  /// No description provided for @chatUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread message} other{{count} unread messages}}'**
  String chatUnreadCount(int count);

  /// No description provided for @chatYouPrefix.
  ///
  /// In en, this message translates to:
  /// **'You: {message}'**
  String chatYouPrefix(String message);

  /// No description provided for @chatMenu.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatMenu;

  /// No description provided for @chatBlock.
  ///
  /// In en, this message translates to:
  /// **'Block chat'**
  String get chatBlock;

  /// No description provided for @chatUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get chatUnblock;

  /// No description provided for @chatBlockConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this chat?'**
  String get chatBlockConfirmTitle;

  /// No description provided for @chatBlockConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Neither of you can send messages until you unblock it. Earlier messages stay.'**
  String get chatBlockConfirmBody;

  /// No description provided for @chatBlockedByYou.
  ///
  /// In en, this message translates to:
  /// **'You blocked this chat. Unblock it to send messages.'**
  String get chatBlockedByYou;

  /// No description provided for @chatBlockedByOther.
  ///
  /// In en, this message translates to:
  /// **'This chat was blocked. You can\'t send messages here.'**
  String get chatBlockedByOther;

  /// No description provided for @chatMessageRemoved.
  ///
  /// In en, this message translates to:
  /// **'This message was removed by our team.'**
  String get chatMessageRemoved;

  /// No description provided for @chatReportMessage.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get chatReportMessage;

  /// No description provided for @reportChatMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this message'**
  String get reportChatMessageTitle;

  /// No description provided for @contentRemovedChatTitle.
  ///
  /// In en, this message translates to:
  /// **'A chat message of yours was removed'**
  String get contentRemovedChatTitle;

  /// No description provided for @adminReportedChatMessage.
  ///
  /// In en, this message translates to:
  /// **'Chat message'**
  String get adminReportedChatMessage;

  /// No description provided for @adminReportPrivateChat.
  ///
  /// In en, this message translates to:
  /// **'private chat'**
  String get adminReportPrivateChat;

  /// No description provided for @adminRemoveChatMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this chat message?'**
  String get adminRemoveChatMessageTitle;

  /// No description provided for @adminRemoveChatMessageMessage.
  ///
  /// In en, this message translates to:
  /// **'It shows as removed in the private chat. The author is told the reason; the removal is recorded in the audit log.'**
  String get adminRemoveChatMessageMessage;

  /// No description provided for @adminChatMessageRemoved.
  ///
  /// In en, this message translates to:
  /// **'Chat message removed.'**
  String get adminChatMessageRemoved;

  /// Body of the notification an author gets when an admin removes their chat message.
  ///
  /// In en, this message translates to:
  /// **'Removed for: {reason}. Tap to open the chat.'**
  String contentRemovedChatBody(String reason);

  /// Screen-reader label of a cart checkbox.
  ///
  /// In en, this message translates to:
  /// **'Select everything from {shop}'**
  String cartSelectShop(String shop);

  /// Screen-reader label of a cart checkbox.
  ///
  /// In en, this message translates to:
  /// **'Select {name} for checkout'**
  String cartSelectItem(String name);

  /// No description provided for @cartSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all items for checkout'**
  String get cartSelectAll;

  /// No description provided for @searchShowingResultsFor.
  ///
  /// In en, this message translates to:
  /// **'No results as typed. Showing results for \"{query}\".'**
  String searchShowingResultsFor(String query);

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching products'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\". Try fewer or different words.'**
  String searchNoResultsBody(String query);

  /// No description provided for @returnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get returnsTitle;

  /// No description provided for @shopReturnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop returns'**
  String get shopReturnsTitle;

  /// No description provided for @returnOrExchange.
  ///
  /// In en, this message translates to:
  /// **'Return or exchange'**
  String get returnOrExchange;

  /// No description provided for @returnRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Return or exchange this order'**
  String get returnRequestTitle;

  /// No description provided for @returnWholeOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what to return; everything is chosen at first. The shop reviews your request first.'**
  String get returnWholeOrderHint;

  /// No description provided for @returnKindRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get returnKindRefund;

  /// No description provided for @returnKindExchange.
  ///
  /// In en, this message translates to:
  /// **'Exchange'**
  String get returnKindExchange;

  /// No description provided for @returnReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get returnReasonLabel;

  /// No description provided for @returnReasonDamaged.
  ///
  /// In en, this message translates to:
  /// **'Arrived damaged'**
  String get returnReasonDamaged;

  /// No description provided for @returnReasonWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong item'**
  String get returnReasonWrongItem;

  /// No description provided for @returnReasonNotAsDescribed.
  ///
  /// In en, this message translates to:
  /// **'Not as described'**
  String get returnReasonNotAsDescribed;

  /// No description provided for @returnReasonChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Changed my mind'**
  String get returnReasonChangedMind;

  /// No description provided for @returnReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get returnReasonOther;

  /// No description provided for @returnNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get returnNoteLabel;

  /// No description provided for @returnNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem in at least 10 characters.'**
  String get returnNoteRequired;

  /// No description provided for @returnSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get returnSubmit;

  /// No description provided for @returnStatusRequested.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the shop'**
  String get returnStatusRequested;

  /// No description provided for @returnStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved: send it back'**
  String get returnStatusApproved;

  /// No description provided for @returnStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get returnStatusRejected;

  /// No description provided for @returnStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get returnStatusCancelled;

  /// No description provided for @returnStatusShippedBack.
  ///
  /// In en, this message translates to:
  /// **'On its way back'**
  String get returnStatusShippedBack;

  /// No description provided for @returnStatusReceived.
  ///
  /// In en, this message translates to:
  /// **'Received by the shop'**
  String get returnStatusReceived;

  /// No description provided for @returnStatusRefundRequested.
  ///
  /// In en, this message translates to:
  /// **'Refund under review'**
  String get returnStatusRefundRequested;

  /// No description provided for @returnStatusReplacementShipped.
  ///
  /// In en, this message translates to:
  /// **'Replacement shipped'**
  String get returnStatusReplacementShipped;

  /// No description provided for @returnAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get returnAddPhoto;

  /// No description provided for @returnCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get returnCancel;

  /// No description provided for @returnAddTracking.
  ///
  /// In en, this message translates to:
  /// **'Add return tracking'**
  String get returnAddTracking;

  /// No description provided for @returnCarrierLabel.
  ///
  /// In en, this message translates to:
  /// **'Carrier'**
  String get returnCarrierLabel;

  /// No description provided for @returnTrackingLabel.
  ///
  /// In en, this message translates to:
  /// **'Tracking number'**
  String get returnTrackingLabel;

  /// No description provided for @returnTrackingRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the carrier and tracking number.'**
  String get returnTrackingRequired;

  /// No description provided for @returnApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get returnApprove;

  /// No description provided for @returnReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get returnReject;

  /// No description provided for @returnApproveNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Return instructions (address, notes)'**
  String get returnApproveNoteLabel;

  /// No description provided for @returnRejectNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Why you decline (the customer sees this)'**
  String get returnRejectNoteLabel;

  /// No description provided for @returnRejectNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Give a reason of at least 10 characters.'**
  String get returnRejectNoteRequired;

  /// No description provided for @returnMarkReceived.
  ///
  /// In en, this message translates to:
  /// **'Mark received'**
  String get returnMarkReceived;

  /// No description provided for @returnShipReplacement.
  ///
  /// In en, this message translates to:
  /// **'Add replacement tracking'**
  String get returnShipReplacement;

  /// No description provided for @returnRestock.
  ///
  /// In en, this message translates to:
  /// **'Put back in stock'**
  String get returnRestock;

  /// No description provided for @returnChooseItems.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one item to return.'**
  String get returnChooseItems;

  /// No description provided for @returnFewer.
  ///
  /// In en, this message translates to:
  /// **'One fewer'**
  String get returnFewer;

  /// No description provided for @returnMore.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get returnMore;

  /// No description provided for @returnUnitsOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String returnUnitsOf(int count, int total);

  /// No description provided for @returnPartOfOrder.
  ///
  /// In en, this message translates to:
  /// **'Part of the order: {items}'**
  String returnPartOfOrder(String items);

  /// No description provided for @returnRefundAmount.
  ///
  /// In en, this message translates to:
  /// **'Refund {amount}'**
  String returnRefundAmount(String amount);

  /// No description provided for @orderPartlyRefunded.
  ///
  /// In en, this message translates to:
  /// **'Partly refunded: {amount}'**
  String orderPartlyRefunded(String amount);

  /// No description provided for @sellerInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Seller information is unavailable'**
  String get sellerInfoUnavailable;

  /// No description provided for @productVariantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Product variants'**
  String get productVariantsTitle;

  /// No description provided for @returnRestockTitle.
  ///
  /// In en, this message translates to:
  /// **'Put the items back in stock?'**
  String get returnRestockTitle;

  /// No description provided for @returnRestockMessage.
  ///
  /// In en, this message translates to:
  /// **'Every item of this order goes back into your stock and the inventory ledger. This cannot be undone.'**
  String get returnRestockMessage;

  /// No description provided for @returnRestockedNote.
  ///
  /// In en, this message translates to:
  /// **'Back in stock'**
  String get returnRestockedNote;

  /// No description provided for @returnsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No returns'**
  String get returnsEmptyTitle;

  /// No description provided for @returnsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Delivered orders can be returned or exchanged within 14 days from the order page.'**
  String get returnsEmptyBody;

  /// No description provided for @shopReturnsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Return requests from customers appear here.'**
  String get shopReturnsEmptyBody;

  /// No description provided for @returnShowWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get returnShowWaiting;

  /// No description provided for @returnShowAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get returnShowAll;

  /// No description provided for @returnRequestedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return requested. You can add photos of what is wrong until the shop decides.'**
  String get returnRequestedMessage;

  /// No description provided for @returnUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return updated.'**
  String get returnUpdatedMessage;

  /// No description provided for @returnNoticeRequested.
  ///
  /// In en, this message translates to:
  /// **'New return request'**
  String get returnNoticeRequested;

  /// No description provided for @returnNoticeApproved.
  ///
  /// In en, this message translates to:
  /// **'Your return was approved'**
  String get returnNoticeApproved;

  /// No description provided for @returnNoticeRejected.
  ///
  /// In en, this message translates to:
  /// **'Your return was declined'**
  String get returnNoticeRejected;

  /// No description provided for @returnNoticeShippedBack.
  ///
  /// In en, this message translates to:
  /// **'A return is on its way back'**
  String get returnNoticeShippedBack;

  /// No description provided for @returnNoticeReceived.
  ///
  /// In en, this message translates to:
  /// **'Your return arrived'**
  String get returnNoticeReceived;

  /// No description provided for @returnNoticeReplacementShipped.
  ///
  /// In en, this message translates to:
  /// **'Your replacement is on its way'**
  String get returnNoticeReplacementShipped;

  /// No description provided for @returnShopNote.
  ///
  /// In en, this message translates to:
  /// **'Shop: {note}'**
  String returnShopNote(String note);

  /// No description provided for @returnFromCustomer.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String returnFromCustomer(String name);

  /// No description provided for @returnOrderShort.
  ///
  /// In en, this message translates to:
  /// **'Order #{id}'**
  String returnOrderShort(String id);

  /// No description provided for @returnSaveParcel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get returnSaveParcel;

  /// No description provided for @passwordShow.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get passwordHide;

  /// No description provided for @mallBadge.
  ///
  /// In en, this message translates to:
  /// **'Mall'**
  String get mallBadge;

  /// No description provided for @checkoutVariantUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The selected product option is no longer available.'**
  String get checkoutVariantUnavailable;

  /// No description provided for @shopCouponCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. SHOP10'**
  String get shopCouponCodeHint;

  /// No description provided for @platformCouponCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. SAVE10'**
  String get platformCouponCodeHint;

  /// No description provided for @checkoutVoucherSaving.
  ///
  /// In en, this message translates to:
  /// **'{code} • Save ฿{amount}'**
  String checkoutVoucherSaving(String code, String amount);

  /// No description provided for @checkoutRemoveVouchers.
  ///
  /// In en, this message translates to:
  /// **'Remove vouchers'**
  String get checkoutRemoveVouchers;

  /// No description provided for @refundOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String refundOrderTitle(String id);

  /// No description provided for @supportSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get supportSubjectLabel;

  /// No description provided for @supportCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get supportCategoryLabel;

  /// No description provided for @supportReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Reply: {subject}'**
  String supportReplyTitle(String subject);

  /// No description provided for @refundReviewNote.
  ///
  /// In en, this message translates to:
  /// **'Refunds are reviewed before provider processing.'**
  String get refundReviewNote;

  /// No description provided for @shareProduct.
  ///
  /// In en, this message translates to:
  /// **'Share product'**
  String get shareProduct;

  /// No description provided for @sellerSummaryError.
  ///
  /// In en, this message translates to:
  /// **'Open the shop directly or retry this summary.'**
  String get sellerSummaryError;

  /// No description provided for @sellerProfileLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading seller profile...'**
  String get sellerProfileLoading;

  /// No description provided for @shopInitialFallback.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get shopInitialFallback;

  /// No description provided for @shopBannerLabel.
  ///
  /// In en, this message translates to:
  /// **'{shop} banner'**
  String shopBannerLabel(String shop);

  /// No description provided for @shopFollowersProducts.
  ///
  /// In en, this message translates to:
  /// **'{followers} followers  •  {products} products'**
  String shopFollowersProducts(String followers, String products);

  /// No description provided for @followerRewardCode.
  ///
  /// In en, this message translates to:
  /// **'Follower reward: {code}'**
  String followerRewardCode(String code);

  /// No description provided for @followShop.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get followShop;

  /// No description provided for @followingShop.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingShop;

  /// No description provided for @languageEnglishNative.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishNative;

  /// No description provided for @languageThaiNative.
  ///
  /// In en, this message translates to:
  /// **'ไทย'**
  String get languageThaiNative;

  /// No description provided for @sellerVoucherAudience.
  ///
  /// In en, this message translates to:
  /// **'Voucher audience'**
  String get sellerVoucherAudience;

  /// No description provided for @sellerFirstFollowerReward.
  ///
  /// In en, this message translates to:
  /// **'First-time follower reward'**
  String get sellerFirstFollowerReward;

  /// No description provided for @variantsHelp.
  ///
  /// In en, this message translates to:
  /// **'Use separate SKU, size/color, price, and stock.'**
  String get variantsHelp;

  /// No description provided for @variantNumber.
  ///
  /// In en, this message translates to:
  /// **'Variant {number}'**
  String variantNumber(int number);

  /// No description provided for @removeVariant.
  ///
  /// In en, this message translates to:
  /// **'Remove variant'**
  String get removeVariant;

  /// No description provided for @skuLabel.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get skuLabel;

  /// No description provided for @optionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Option name'**
  String get optionNameLabel;

  /// No description provided for @sizeOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Size (optional)'**
  String get sizeOptionalLabel;

  /// No description provided for @colorOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Color (optional)'**
  String get colorOptionalLabel;

  /// No description provided for @shopProfileIntro.
  ///
  /// In en, this message translates to:
  /// **'Keep the public information customers use to trust your shop accurate and easy to understand.'**
  String get shopProfileIntro;

  /// No description provided for @shopDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop description'**
  String get shopDescriptionLabel;

  /// No description provided for @shopLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop location'**
  String get shopLocationLabel;

  /// No description provided for @logoUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Logo HTTPS URL'**
  String get logoUrlLabel;

  /// No description provided for @bannerUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Banner HTTPS URL'**
  String get bannerUrlLabel;

  /// No description provided for @shippingPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Shipping policy'**
  String get shippingPolicyLabel;

  /// No description provided for @returnPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Return policy'**
  String get returnPolicyLabel;

  /// No description provided for @shareSeller.
  ///
  /// In en, this message translates to:
  /// **'Share seller'**
  String get shareSeller;

  /// No description provided for @shopBestsellers.
  ///
  /// In en, this message translates to:
  /// **'Bestsellers'**
  String get shopBestsellers;

  /// No description provided for @shopNewArrivals.
  ///
  /// In en, this message translates to:
  /// **'New arrivals'**
  String get shopNewArrivals;

  /// No description provided for @shopNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching products'**
  String get shopNoMatchTitle;

  /// No description provided for @shopNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another search, category, or sort.'**
  String get shopNoMatchMessage;

  /// No description provided for @shopAllProducts.
  ///
  /// In en, this message translates to:
  /// **'All products'**
  String get shopAllProducts;

  /// No description provided for @shopItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String shopItemCount(int count);

  /// No description provided for @shopSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search this shop'**
  String get shopSearchHint;

  /// No description provided for @shopAlertsDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable shop alerts'**
  String get shopAlertsDisable;

  /// No description provided for @shopAlertsEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable shop alerts'**
  String get shopAlertsEnable;

  /// No description provided for @shopStatRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get shopStatRating;

  /// No description provided for @shopStatSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get shopStatSold;

  /// No description provided for @shopStatResponse.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get shopStatResponse;

  /// No description provided for @shopStatOnTimeShip.
  ///
  /// In en, this message translates to:
  /// **'On-time ship'**
  String get shopStatOnTimeShip;

  /// No description provided for @shopStatAvgShip.
  ///
  /// In en, this message translates to:
  /// **'Avg ship'**
  String get shopStatAvgShip;

  /// No description provided for @shopStatFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get shopStatFollowers;

  /// No description provided for @pageOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pageOfTotal(int page, int total);

  /// No description provided for @noAdminReturns.
  ///
  /// In en, this message translates to:
  /// **'No returns here.'**
  String get noAdminReturns;

  /// No description provided for @adminReturnsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get adminReturnsOpen;

  /// No description provided for @adminReturnsClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get adminReturnsClosed;

  /// No description provided for @adminReturnParties.
  ///
  /// In en, this message translates to:
  /// **'{customer} → {shop}'**
  String adminReturnParties(String customer, String shop);

  /// No description provided for @unitsReturned.
  ///
  /// In en, this message translates to:
  /// **'Units returned'**
  String get unitsReturned;

  /// No description provided for @returnsByProduct.
  ///
  /// In en, this message translates to:
  /// **'Returns by product'**
  String get returnsByProduct;

  /// No description provided for @returnedOfSold.
  ///
  /// In en, this message translates to:
  /// **'{returned} of {sold} returned · {rate}'**
  String returnedOfSold(int returned, int sold, String rate);

  /// No description provided for @returnedUnits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 returned} other{{count} returned}}'**
  String returnedUnits(int count);

  /// No description provided for @returnReasonUnits.
  ///
  /// In en, this message translates to:
  /// **'{reason}: {units}'**
  String returnReasonUnits(String reason, int units);

  /// No description provided for @noReturnsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No returns from orders in this period.'**
  String get noReturnsInPeriod;

  /// No description provided for @signOutSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get signOutSessionExpired;

  /// No description provided for @signOutSessionNotRestored.
  ///
  /// In en, this message translates to:
  /// **'We could not restore your session. Please sign in again.'**
  String get signOutSessionNotRestored;

  /// No description provided for @productImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Add products from a file'**
  String get productImportTitle;

  /// No description provided for @productImportHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill in the template in Excel or Google Sheets, one product per line, and save it as CSV. You see everything before it is added. Photos and options are added to each product afterwards.'**
  String get productImportHelp;

  /// No description provided for @productImportGetTemplate.
  ///
  /// In en, this message translates to:
  /// **'Get the template'**
  String get productImportGetTemplate;

  /// No description provided for @productImportChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get productImportChooseFile;

  /// No description provided for @productImportTemplate.
  ///
  /// In en, this message translates to:
  /// **'name,description,category,price,stock\nCanvas tote bag,Strong cotton with an inside pocket,Fashion,290,25\nDesk lamp,\"Warm light, three levels\",Electronics,\"1,290.50\",10\n'**
  String get productImportTemplate;

  /// No description provided for @productImportReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No product can be added yet} one{1 product can be added} other{{count} products can be added}}'**
  String productImportReady(int count);

  /// No description provided for @productImportAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No product was added} one{1 product added} other{{count} products added}}'**
  String productImportAdded(int count);

  /// No description provided for @productImportAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Add 1 product} other{Add {count} products}}'**
  String productImportAdd(int count);

  /// No description provided for @productImportRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 line needs a fix and is left out. Fix it in your file and choose the file again.} other{{count} lines need a fix and are left out. Fix them in your file and choose the file again.}}'**
  String productImportRefused(int count);

  /// No description provided for @productImportRow.
  ///
  /// In en, this message translates to:
  /// **'Line {row}'**
  String productImportRow(int row);

  /// No description provided for @productImportColumn.
  ///
  /// In en, this message translates to:
  /// **'{column, select, name{name} description{description} category{category} price{price} stock{stock} other{{column}}}'**
  String productImportColumn(String column);

  /// No description provided for @productImportRequired.
  ///
  /// In en, this message translates to:
  /// **'The {column} is missing'**
  String productImportRequired(String column);

  /// No description provided for @productImportTooLong.
  ///
  /// In en, this message translates to:
  /// **'The {column} is too long'**
  String productImportTooLong(String column);

  /// No description provided for @productImportOther.
  ///
  /// In en, this message translates to:
  /// **'The {column} was not accepted'**
  String productImportOther(String column);

  /// No description provided for @productImportUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'This is not one of the shop\'s categories; the product form lists them'**
  String get productImportUnknownCategory;

  /// No description provided for @productImportInvalidPrice.
  ///
  /// In en, this message translates to:
  /// **'Write the price as a number from 1 to 1,000,000, like 1290.50'**
  String get productImportInvalidPrice;

  /// No description provided for @productImportInvalidStock.
  ///
  /// In en, this message translates to:
  /// **'Write the stock as a whole number from 0 to 1,000,000'**
  String get productImportInvalidStock;

  /// No description provided for @productImportDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This name is already on an earlier line'**
  String get productImportDuplicate;

  /// No description provided for @productImportAlreadyInShop.
  ///
  /// In en, this message translates to:
  /// **'Your shop already has a product with this name'**
  String get productImportAlreadyInShop;

  /// No description provided for @productImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be read. Save it as CSV and try again.'**
  String get productImportUnreadable;

  /// No description provided for @productImportEmpty.
  ///
  /// In en, this message translates to:
  /// **'The file has no products.'**
  String get productImportEmpty;

  /// No description provided for @productImportColumns.
  ///
  /// In en, this message translates to:
  /// **'The first line must have the column titles of the file you downloaded.'**
  String get productImportColumns;

  /// No description provided for @productImportTooManyRows.
  ///
  /// In en, this message translates to:
  /// **'The file is too large. Split it into smaller files.'**
  String get productImportTooManyRows;

  /// No description provided for @recommendedForYou.
  ///
  /// In en, this message translates to:
  /// **'Recommended for you'**
  String get recommendedForYou;

  /// No description provided for @boughtTogether.
  ///
  /// In en, this message translates to:
  /// **'Often bought together'**
  String get boughtTogether;

  /// No description provided for @similarProducts.
  ///
  /// In en, this message translates to:
  /// **'Similar products'**
  String get similarProducts;

  /// No description provided for @parcelPickedUp.
  ///
  /// In en, this message translates to:
  /// **'Picked up by the carrier'**
  String get parcelPickedUp;

  /// No description provided for @parcelInTransit.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get parcelInTransit;

  /// No description provided for @parcelOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get parcelOutForDelivery;

  /// No description provided for @parcelFollowedAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Followed automatically: the order becomes delivered by itself.'**
  String get parcelFollowedAutomatically;

  /// No description provided for @sellerReviewsTab.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get sellerReviewsTab;

  /// No description provided for @sellerReviewsUnreplied.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a reply'**
  String get sellerReviewsUnreplied;

  /// No description provided for @sellerReviewsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get sellerReviewsAll;

  /// No description provided for @noUnrepliedReviews.
  ///
  /// In en, this message translates to:
  /// **'Every review has a reply.'**
  String get noUnrepliedReviews;

  /// No description provided for @noSellerReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews of your products appear here.'**
  String get noSellerReviews;

  /// No description provided for @replyToReview.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get replyToReview;

  /// No description provided for @editReply.
  ///
  /// In en, this message translates to:
  /// **'Edit reply'**
  String get editReply;

  /// No description provided for @removeReply.
  ///
  /// In en, this message translates to:
  /// **'Remove reply'**
  String get removeReply;

  /// No description provided for @replyFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Your public reply'**
  String get replyFieldLabel;

  /// No description provided for @replySaved.
  ///
  /// In en, this message translates to:
  /// **'Reply saved. Everyone can see it.'**
  String get replySaved;

  /// No description provided for @replyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Reply removed.'**
  String get replyRemoved;

  /// No description provided for @shopReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reply from the shop'**
  String get shopReplyLabel;

  /// No description provided for @adminRemoveReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the shop\'s reply?'**
  String get adminRemoveReplyTitle;

  /// No description provided for @adminRemoveReplyMessage.
  ///
  /// In en, this message translates to:
  /// **'The review stays without the reply. The shop is told the reason; the removal is audited.'**
  String get adminRemoveReplyMessage;

  /// No description provided for @adminReviewReplyRemoved.
  ///
  /// In en, this message translates to:
  /// **'The reply was removed and the shop notified.'**
  String get adminReviewReplyRemoved;

  /// No description provided for @contentRemovedReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your reply to a review was removed'**
  String get contentRemovedReplyTitle;

  /// No description provided for @buyAgain.
  ///
  /// In en, this message translates to:
  /// **'Buy again'**
  String get buyAgain;

  /// No description provided for @buyAgainNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing from this order can be bought now'**
  String get buyAgainNothingTitle;

  /// No description provided for @buyAgainSomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Some products could not be added'**
  String get buyAgainSomeTitle;

  /// No description provided for @buyAgainSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out.'**
  String get buyAgainSoldOut;

  /// No description provided for @buyAgainUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No longer for sale.'**
  String get buyAgainUnavailable;

  /// No description provided for @buyAgainFewerLeft.
  ///
  /// In en, this message translates to:
  /// **'Only {added} of {requested} added: no more in stock.'**
  String buyAgainFewerLeft(int added, int requested);

  /// No description provided for @buyAgainOpenCart.
  ///
  /// In en, this message translates to:
  /// **'Open cart'**
  String get buyAgainOpenCart;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @shopOnHolidayUntil.
  ///
  /// In en, this message translates to:
  /// **'This shop is on holiday and takes orders again on {date}.'**
  String shopOnHolidayUntil(String date);

  /// No description provided for @namedShopOnHolidayUntil.
  ///
  /// In en, this message translates to:
  /// **'{shop} is on holiday and takes orders again on {date}.'**
  String namedShopOnHolidayUntil(String shop, String date);

  /// No description provided for @shopHolidayCheckoutHelp.
  ///
  /// In en, this message translates to:
  /// **'Go back and leave out its products to order the rest now.'**
  String get shopHolidayCheckoutHelp;

  /// No description provided for @shopOnHolidayError.
  ///
  /// In en, this message translates to:
  /// **'A shop in this order is on holiday and takes no orders until it is back.'**
  String get shopOnHolidayError;

  /// No description provided for @shopHolidayTitle.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get shopHolidayTitle;

  /// No description provided for @shopHolidayHelp.
  ///
  /// In en, this message translates to:
  /// **'Your shop and products stay visible, but nobody can order until you are back. Orders you already have still need to be sent.'**
  String get shopHolidayHelp;

  /// No description provided for @shopHolidayStart.
  ///
  /// In en, this message translates to:
  /// **'Close for a holiday'**
  String get shopHolidayStart;

  /// No description provided for @shopHolidayEnd.
  ///
  /// In en, this message translates to:
  /// **'Open the shop now'**
  String get shopHolidayEnd;

  /// No description provided for @shopHolidayReturnDate.
  ///
  /// In en, this message translates to:
  /// **'First day you take orders again'**
  String get shopHolidayReturnDate;

  /// No description provided for @shopHolidayMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Message for customers'**
  String get shopHolidayMessageTitle;

  /// No description provided for @shopHolidayMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get shopHolidayMessageLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @clearRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Clear recent searches'**
  String get clearRecentSearches;

  /// No description provided for @searchKindCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get searchKindCategory;

  /// No description provided for @searchKindShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get searchKindShop;

  /// No description provided for @productFilesMenu.
  ///
  /// In en, this message translates to:
  /// **'Product files'**
  String get productFilesMenu;

  /// No description provided for @productUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Change prices and stock from a file'**
  String get productUpdateTitle;

  /// No description provided for @productUpdateHelp.
  ///
  /// In en, this message translates to:
  /// **'Download your products, change the price and stock columns in Excel or Google Sheets, and save as CSV. Leave the other columns as they are. You see every change before it is saved.'**
  String get productUpdateHelp;

  /// No description provided for @productUpdateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download my products'**
  String get productUpdateDownload;

  /// No description provided for @productUpdateChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose the edited file'**
  String get productUpdateChooseFile;

  /// No description provided for @productUpdateReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to change} one{1 change, not saved yet} other{{count} changes, not saved yet}}'**
  String productUpdateReady(int count);

  /// No description provided for @productUpdateSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing was changed} one{1 change saved} other{{count} changes saved}}'**
  String productUpdateSaved(int count);

  /// No description provided for @productUpdateSave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Save 1 change} other{Save {count} changes}}'**
  String productUpdateSave(int count);

  /// No description provided for @productUpdatePriceChange.
  ///
  /// In en, this message translates to:
  /// **'Price {from} → {to}'**
  String productUpdatePriceChange(String from, String to);

  /// No description provided for @productUpdateStockChange.
  ///
  /// In en, this message translates to:
  /// **'Stock {from} → {to}'**
  String productUpdateStockChange(int from, int to);

  /// No description provided for @productUpdateUnknownProduct.
  ///
  /// In en, this message translates to:
  /// **'Your shop has no such product. Do not change the ID columns.'**
  String get productUpdateUnknownProduct;

  /// No description provided for @productUpdateStockMoved.
  ///
  /// In en, this message translates to:
  /// **'The stock is {stock} now: something was sold or restocked since the download'**
  String productUpdateStockMoved(String stock);

  /// No description provided for @orderEmailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order emails'**
  String get orderEmailsTitle;

  /// No description provided for @orderEmailsBody.
  ///
  /// In en, this message translates to:
  /// **'An email when your order is paid, shipped, delivered or refunded. Sent once your email address is verified.'**
  String get orderEmailsBody;

  /// No description provided for @reviewHelpful.
  ///
  /// In en, this message translates to:
  /// **'Helpful'**
  String get reviewHelpful;

  /// No description provided for @reviewHelpfulCount.
  ///
  /// In en, this message translates to:
  /// **'Helpful ({count})'**
  String reviewHelpfulCount(int count);

  /// No description provided for @reviewOrderNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get reviewOrderNewest;

  /// No description provided for @reviewOrderHelpful.
  ///
  /// In en, this message translates to:
  /// **'Most helpful'**
  String get reviewOrderHelpful;

  /// No description provided for @reviewOwnVote.
  ///
  /// In en, this message translates to:
  /// **'You cannot vote on your own review or on reviews of your products.'**
  String get reviewOwnVote;

  /// Two short facts on one line.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String joinedFacts(String first, String second);

  /// No description provided for @adminRemovePhotoNumber.
  ///
  /// In en, this message translates to:
  /// **'Remove photo {number}'**
  String adminRemovePhotoNumber(int number);

  /// No description provided for @adminReportReasons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 report} other{{count} reports}}: {reasons}'**
  String adminReportReasons(int count, String reasons);

  /// No description provided for @checkoutCount.
  ///
  /// In en, this message translates to:
  /// **'Checkout ({count})'**
  String checkoutCount(int count);

  /// No description provided for @nextStatusCheckAt.
  ///
  /// In en, this message translates to:
  /// **'Next status check: {time}'**
  String nextStatusCheckAt(String time);

  /// No description provided for @orderShipToName.
  ///
  /// In en, this message translates to:
  /// **'Ship to: {name}'**
  String orderShipToName(String name);

  /// No description provided for @flashSalePercentOff.
  ///
  /// In en, this message translates to:
  /// **'Flash sale -{percent}%'**
  String flashSalePercentOff(int percent);

  /// No description provided for @couponUses.
  ///
  /// In en, this message translates to:
  /// **'{used}/{limit} used'**
  String couponUses(int used, String limit);

  /// No description provided for @couponEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String couponEnds(String date);

  /// No description provided for @percentOff.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String percentOff(int percent);

  /// No description provided for @ratingFourUp.
  ///
  /// In en, this message translates to:
  /// **'4 stars and up'**
  String get ratingFourUp;

  /// No description provided for @amountOff.
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String amountOff(String amount);

  /// No description provided for @saveForLater.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get saveForLater;

  /// No description provided for @savedForLater.
  ///
  /// In en, this message translates to:
  /// **'Saved for later ({count})'**
  String savedForLater(int count);

  /// No description provided for @savedQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity {count}'**
  String savedQuantity(int count);

  /// No description provided for @moveToCart.
  ///
  /// In en, this message translates to:
  /// **'Move to cart'**
  String get moveToCart;

  /// No description provided for @removeSaved.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from saved items'**
  String removeSaved(String name);

  /// No description provided for @savedItemsFull.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 50 products for later. Remove one first.'**
  String get savedItemsFull;

  /// No description provided for @stockForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'How long stock lasts'**
  String get stockForecastTitle;

  /// No description provided for @stockForecastHelp.
  ///
  /// In en, this message translates to:
  /// **'At the pace of the last 30 days, soonest first. Products that did not sell are not listed.'**
  String get stockForecastHelp;

  /// No description provided for @stockForecastDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Gone within a day} =1{About 1 day left} other{About {days} days left}}'**
  String stockForecastDays(int days);

  /// No description provided for @stockForecastPace.
  ///
  /// In en, this message translates to:
  /// **'{stock} in stock · {units} sold in {days, plural, =1{1 day} other{{days} days}}'**
  String stockForecastPace(int stock, int units, int days);

  /// No description provided for @stockForecastEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to forecast yet'**
  String get stockForecastEmpty;

  /// No description provided for @stockForecastEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Products appear here once they sell.'**
  String get stockForecastEmptyMessage;

  /// No description provided for @stockAlertAdd.
  ///
  /// In en, this message translates to:
  /// **'Set a low-stock alert'**
  String get stockAlertAdd;

  /// No description provided for @stockAlertAt.
  ///
  /// In en, this message translates to:
  /// **'Alert at {count} or fewer'**
  String stockAlertAt(int count);

  /// No description provided for @stockAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert'**
  String get stockAlertTitle;

  /// No description provided for @stockAlertHelp.
  ///
  /// In en, this message translates to:
  /// **'You get one notification when {product} runs low. Each size or colour counts on its own.'**
  String stockAlertHelp(String product);

  /// No description provided for @stockAlertLimit.
  ///
  /// In en, this message translates to:
  /// **'Units left'**
  String get stockAlertLimit;

  /// No description provided for @stockAlertInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 9999.'**
  String get stockAlertInvalid;

  /// No description provided for @stockAlertOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get stockAlertOff;

  /// No description provided for @stockAlertSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get stockAlertSave;

  /// No description provided for @stockAlertSaved.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert saved.'**
  String get stockAlertSaved;

  /// No description provided for @lowStockNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStockNoticeTitle;

  /// No description provided for @lowStockNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{product}: {left} left.'**
  String lowStockNoticeBody(String product, String left);

  /// No description provided for @quickRepliesTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick replies'**
  String get quickRepliesTitle;

  /// No description provided for @quickRepliesHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap one to put it into your message.'**
  String get quickRepliesHelp;

  /// No description provided for @quickRepliesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Save short answers you send often, then add them to a message with one tap.'**
  String get quickRepliesEmpty;

  /// No description provided for @quickReplyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a quick reply'**
  String get quickReplyAdd;

  /// No description provided for @quickReplyEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get quickReplyEdit;

  /// No description provided for @quickReplyMenu.
  ///
  /// In en, this message translates to:
  /// **'Edit or delete'**
  String get quickReplyMenu;

  /// No description provided for @quickReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get quickReplyLabel;

  /// No description provided for @quickReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Yes, it is in stock.'**
  String get quickReplyHint;

  /// No description provided for @quickReplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write the reply first.'**
  String get quickReplyEmpty;

  /// No description provided for @downloadOrders.
  ///
  /// In en, this message translates to:
  /// **'Download orders'**
  String get downloadOrders;

  /// No description provided for @downloadOrdersDays.
  ///
  /// In en, this message translates to:
  /// **'Orders placed on these days'**
  String get downloadOrdersDays;

  /// No description provided for @downloadOrdersSave.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadOrdersSave;

  /// No description provided for @downloadOrdersFewerDays.
  ///
  /// In en, this message translates to:
  /// **'Choose fewer days: at most one year and 5,000 orders per file.'**
  String get downloadOrdersFewerDays;

  /// No description provided for @packingSlip.
  ///
  /// In en, this message translates to:
  /// **'Packing slip'**
  String get packingSlip;

  /// No description provided for @packingSlipUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A packing slip is available for paid orders that were not cancelled or refunded.'**
  String get packingSlipUnavailable;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Signed-in devices'**
  String get devicesTitle;

  /// No description provided for @devicesHelp.
  ///
  /// In en, this message translates to:
  /// **'Your account is signed in here. If you do not know a device, sign it out and change your password.'**
  String get devicesHelp;

  /// No description provided for @deviceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get deviceUnknown;

  /// No description provided for @deviceThisOne.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get deviceThisOne;

  /// No description provided for @deviceLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used {time}'**
  String deviceLastUsed(String time);

  /// No description provided for @deviceSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in {time}'**
  String deviceSignedIn(String time);

  /// No description provided for @devicesSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get devicesSignOut;

  /// No description provided for @devicesSignOutOne.
  ///
  /// In en, this message translates to:
  /// **'Sign out {name}?'**
  String devicesSignOutOne(String name);

  /// No description provided for @devicesSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'It must sign in again with your password and gets no more notifications.'**
  String get devicesSignOutBody;

  /// No description provided for @devicesSignOutOthers.
  ///
  /// In en, this message translates to:
  /// **'Sign out all other devices'**
  String get devicesSignOutOthers;

  /// No description provided for @devicesSignOutOthersConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out all other devices?'**
  String get devicesSignOutOthersConfirm;

  /// No description provided for @devicesSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out.'**
  String get devicesSignedOut;

  /// No description provided for @reviewFilterStars.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, one{1 star} other{{stars} stars}}, {count, plural, one{1 review} other{{count} reviews}}'**
  String reviewFilterStars(int stars, int count);

  /// No description provided for @reviewFilterPhotos.
  ///
  /// In en, this message translates to:
  /// **'With photos ({count})'**
  String reviewFilterPhotos(int count);

  /// No description provided for @reviewFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviews match this choice.'**
  String get reviewFilterEmpty;

  /// No description provided for @reviewFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Show all reviews'**
  String get reviewFilterClear;

  /// No description provided for @ordersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Product, shop or order number'**
  String get ordersSearchHint;

  /// No description provided for @shopOrdersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Product, customer, order or parcel number'**
  String get shopOrdersSearchHint;

  /// No description provided for @orderGroupAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get orderGroupAll;

  /// No description provided for @orderGroupToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get orderGroupToPay;

  /// No description provided for @orderGroupToShip.
  ///
  /// In en, this message translates to:
  /// **'To ship'**
  String get orderGroupToShip;

  /// No description provided for @ordersNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No orders match'**
  String get ordersNoMatch;

  /// No description provided for @ordersNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another word or status.'**
  String get ordersNoMatchMessage;

  /// No description provided for @ordersShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all orders'**
  String get ordersShowAll;

  /// No description provided for @newSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'New sign-in to your account'**
  String get newSignInTitle;

  /// No description provided for @newSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Signed in on {device}. If this was not you, change your password and sign that device out.'**
  String newSignInBody(String device);

  /// No description provided for @newSignInBodyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Signed in on an unknown device. If this was not you, change your password and sign that device out.'**
  String get newSignInBodyUnknown;

  /// No description provided for @shopStatUnrated.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get shopStatUnrated;

  /// No description provided for @hideProduct.
  ///
  /// In en, this message translates to:
  /// **'Hide from shop'**
  String get hideProduct;

  /// No description provided for @showProduct.
  ///
  /// In en, this message translates to:
  /// **'Show in shop'**
  String get showProduct;

  /// No description provided for @productHiddenLabel.
  ///
  /// In en, this message translates to:
  /// **'Hidden from shoppers'**
  String get productHiddenLabel;

  /// No description provided for @productHiddenDone.
  ///
  /// In en, this message translates to:
  /// **'{name} is hidden. Its reviews and sales history stay.'**
  String productHiddenDone(String name);

  /// No description provided for @productShownDone.
  ///
  /// In en, this message translates to:
  /// **'{name} is back in your shop.'**
  String productShownDone(String name);

  /// No description provided for @chatSendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Send a photo'**
  String get chatSendPhoto;

  /// No description provided for @chatSendPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this photo?'**
  String get chatSendPhotoTitle;

  /// No description provided for @chatPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhoto;

  /// No description provided for @chatPhotoSent.
  ///
  /// In en, this message translates to:
  /// **'Sent a photo'**
  String get chatPhotoSent;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'No connection. You see what was loaded before; buying works again once you are connected.'**
  String get offlineNotice;

  /// No description provided for @offlineCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get offlineCheck;

  /// No description provided for @staffTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop staff'**
  String get staffTitle;

  /// No description provided for @staffPeopleTab.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get staffPeopleTab;

  /// No description provided for @staffActivityTab.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get staffActivityTab;

  /// No description provided for @staffIntro.
  ///
  /// In en, this message translates to:
  /// **'Staff help run the shop with their own account. You decide what each of them can do.'**
  String get staffIntro;

  /// No description provided for @staffInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite staff'**
  String get staffInvite;

  /// No description provided for @staffSendInvitation.
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get staffSendInvitation;

  /// No description provided for @staffInviteHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address of the person\'s account. They accept the invitation in the app, on their Account page, once that address is confirmed.'**
  String get staffInviteHint;

  /// No description provided for @staffPermissionProducts.
  ///
  /// In en, this message translates to:
  /// **'Products and stock'**
  String get staffPermissionProducts;

  /// No description provided for @staffPermissionOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders and returns'**
  String get staffPermissionOrders;

  /// No description provided for @staffPermissionCustomers.
  ///
  /// In en, this message translates to:
  /// **'Chats, questions and reviews'**
  String get staffPermissionCustomers;

  /// No description provided for @staffOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Payouts, sales figures, coupons, flash sales, the shop page and staff stay with you.'**
  String get staffOwnerOnly;

  /// No description provided for @staffWaiting.
  ///
  /// In en, this message translates to:
  /// **'Invitation not accepted yet'**
  String get staffWaiting;

  /// No description provided for @staffInvited.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent'**
  String get staffInvited;

  /// No description provided for @staffSaved.
  ///
  /// In en, this message translates to:
  /// **'Permissions saved'**
  String get staffSaved;

  /// No description provided for @staffRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from the shop'**
  String get staffRemoved;

  /// No description provided for @staffRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from the shop?'**
  String get staffRemoveTitle;

  /// No description provided for @staffRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{email} loses access to the shop at once.'**
  String staffRemoveBody(String email);

  /// No description provided for @staffActivityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get staffActivityEmpty;

  /// No description provided for @staffActivityHint.
  ///
  /// In en, this message translates to:
  /// **'What staff do for the shop shows here for 90 days.'**
  String get staffActivityHint;

  /// No description provided for @staffAction.
  ///
  /// In en, this message translates to:
  /// **'{action, select, product_created{Added a product} product_updated{Changed a product} product_deleted{Deleted a product} quantity_discount_changed{Changed a quantity discount} product_copied{Copied a product} product_hidden{Hid a product} product_shown{Showed a hidden product} products_imported{Added products from a file} products_downloaded{Downloaded the product file} products_file_updated{Changed products with a file} products_changed{Changed several products} stock_alert_changed{Changed a low-stock alert} orders_downloaded{Downloaded orders} orders_shipped{Shipped several orders} packing_slip_downloaded{Downloaded a packing slip} order_updated{Updated an order} return_approved{Approved a return} return_rejected{Declined a return} return_received{Received a return} replacement_sent{Sent a replacement} return_restocked{Put a return back into stock} shop_sections_changed{Changed the shop page sections} auto_reply_changed{Changed the automatic chat answer} quick_replies_changed{Changed the quick replies} question_answered{Answered a question} review_replied{Replied to a review} review_reply_removed{Removed a reply to a review} message_sent{Sent a chat message} chat_blocked{Blocked a chat} chat_unblocked{Unblocked a chat} other{{action}}}'**
  String staffAction(String action);

  /// No description provided for @shopWorkTitle.
  ///
  /// In en, this message translates to:
  /// **'Work for a shop'**
  String get shopWorkTitle;

  /// No description provided for @shopWorkAt.
  ///
  /// In en, this message translates to:
  /// **'You work for {shop}'**
  String shopWorkAt(String shop);

  /// No description provided for @shopWorkInvitation.
  ///
  /// In en, this message translates to:
  /// **'{shop} invites you to help run the shop'**
  String shopWorkInvitation(String shop);

  /// No description provided for @shopWorkMay.
  ///
  /// In en, this message translates to:
  /// **'You can work on: {permissions}'**
  String shopWorkMay(String permissions);

  /// No description provided for @shopWorkLogged.
  ///
  /// In en, this message translates to:
  /// **'The owner can see what you do for the shop, with your name and email address.'**
  String get shopWorkLogged;

  /// No description provided for @shopWorkLeave.
  ///
  /// In en, this message translates to:
  /// **'Stop working for this shop'**
  String get shopWorkLeave;

  /// No description provided for @shopWorkAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get shopWorkAccept;

  /// No description provided for @shopWorkDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get shopWorkDecline;

  /// No description provided for @shopWorkEmpty.
  ///
  /// In en, this message translates to:
  /// **'No shop'**
  String get shopWorkEmpty;

  /// No description provided for @shopWorkEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Invitations from shops show here once your email address is confirmed.'**
  String get shopWorkEmptyHint;

  /// No description provided for @staffExistsError.
  ///
  /// In en, this message translates to:
  /// **'This person is already invited or works for the shop'**
  String get staffExistsError;

  /// No description provided for @staffLimitError.
  ///
  /// In en, this message translates to:
  /// **'A shop can have at most 20 staff, invitations included'**
  String get staffLimitError;

  /// No description provided for @invalidStaffError.
  ///
  /// In en, this message translates to:
  /// **'Enter another person\'s email address and choose what they can do'**
  String get invalidStaffError;

  /// No description provided for @staffNotAllowedError.
  ///
  /// In en, this message translates to:
  /// **'Sellers and people who already work for a shop cannot join another one'**
  String get staffNotAllowedError;

  /// No description provided for @staffPermissionError.
  ///
  /// In en, this message translates to:
  /// **'The shop\'s owner has not allowed this'**
  String get staffPermissionError;

  /// No description provided for @staffSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get staffSave;

  /// No description provided for @checkoutNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note to the shop (optional)'**
  String get checkoutNoteTitle;

  /// No description provided for @checkoutNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For example: leave it at the front desk'**
  String get checkoutNoteHint;

  /// No description provided for @orderCustomerNote.
  ///
  /// In en, this message translates to:
  /// **'Note to the shop'**
  String get orderCustomerNote;

  /// No description provided for @invalidOrderNoteError.
  ///
  /// In en, this message translates to:
  /// **'A note to the shop has at most 300 characters.'**
  String get invalidOrderNoteError;

  /// No description provided for @reviewRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Review reminders'**
  String get reviewRemindersTitle;

  /// No description provided for @reviewRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'One reminder per order, three days after delivery.'**
  String get reviewRemindersBody;

  /// No description provided for @reviewReminderNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate your purchase'**
  String get reviewReminderNoticeTitle;

  /// No description provided for @reviewReminderNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'How do you like {product}? Your review helps other shoppers.'**
  String reviewReminderNoticeBody(String product);

  /// No description provided for @reviewReminderNoticeBodyMore.
  ///
  /// In en, this message translates to:
  /// **'How do you like {product} and {count} more? Your review helps other shoppers.'**
  String reviewReminderNoticeBodyMore(String product, int count);

  /// No description provided for @cartRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart reminders'**
  String get cartRemindersTitle;

  /// No description provided for @cartRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'One reminder when you leave your cart for three days.'**
  String get cartRemindersBody;

  /// No description provided for @cartReminderNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Still thinking it over?'**
  String get cartReminderNoticeTitle;

  /// No description provided for @cartReminderNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{product} is still in your cart.'**
  String cartReminderNoticeBody(String product);

  /// No description provided for @cartReminderNoticeBodyMore.
  ///
  /// In en, this message translates to:
  /// **'{product} and {count} more are still in your cart.'**
  String cartReminderNoticeBodyMore(String product, int count);

  /// No description provided for @changeEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmailTitle;

  /// No description provided for @changeEmailIntro.
  ///
  /// In en, this message translates to:
  /// **'You sign in with {email}. We send a 6-digit code to the new address; the account changes only once you enter it.'**
  String changeEmailIntro(String email);

  /// No description provided for @changeEmailNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get changeEmailNewLabel;

  /// No description provided for @changeEmailUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Your account uses this email already'**
  String get changeEmailUnchanged;

  /// No description provided for @changeEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'Another account uses this email'**
  String get changeEmailTaken;

  /// No description provided for @changeEmailCodeSent.
  ///
  /// In en, this message translates to:
  /// **'A code is on its way to {email}. It expires in 10 minutes.'**
  String changeEmailCodeSent(String email);

  /// No description provided for @changeEmailTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get changeEmailTooSoon;

  /// No description provided for @changeEmailDone.
  ///
  /// In en, this message translates to:
  /// **'You sign in with {email} from now on.'**
  String changeEmailDone(String email);

  /// No description provided for @emailChangedNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your email address was changed'**
  String get emailChangedNoticeTitle;

  /// No description provided for @emailChangedNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'You sign in with {email} now. If this was not you, change your password and contact support.'**
  String emailChangedNoticeBody(String email);

  /// No description provided for @variantPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of this option (optional)'**
  String get variantPhoto;

  /// No description provided for @variantPhotoAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add product photos below, then choose the one that shows this option.'**
  String get variantPhotoAddFirst;

  /// No description provided for @variantPhotoNumber.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String variantPhotoNumber(int number);

  /// No description provided for @productStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Goes on sale'**
  String get productStartTitle;

  /// No description provided for @productStartNow.
  ///
  /// In en, this message translates to:
  /// **'Right away'**
  String get productStartNow;

  /// No description provided for @productStartLater.
  ///
  /// In en, this message translates to:
  /// **'At a set time'**
  String get productStartLater;

  /// No description provided for @productStartHelp.
  ///
  /// In en, this message translates to:
  /// **'Shoppers cannot see it before then. Your followers hear about it at that moment.'**
  String get productStartHelp;

  /// No description provided for @productStartPassed.
  ///
  /// In en, this message translates to:
  /// **'Choose a time that has not passed yet.'**
  String get productStartPassed;

  /// No description provided for @productPlanStart.
  ///
  /// In en, this message translates to:
  /// **'Plan a start'**
  String get productPlanStart;

  /// No description provided for @productChangeStart.
  ///
  /// In en, this message translates to:
  /// **'Change the start'**
  String get productChangeStart;

  /// No description provided for @productPlannedLabel.
  ///
  /// In en, this message translates to:
  /// **'On sale from {time}'**
  String productPlannedLabel(String time);

  /// No description provided for @productPlannedDone.
  ///
  /// In en, this message translates to:
  /// **'{name} goes on sale {time}.'**
  String productPlannedDone(String name, String time);

  /// No description provided for @voucherWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'My vouchers'**
  String get voucherWalletTitle;

  /// No description provided for @voucherWalletEmpty.
  ///
  /// In en, this message translates to:
  /// **'No vouchers saved'**
  String get voucherWalletEmpty;

  /// No description provided for @voucherWalletEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save vouchers on a shop\'s page to use them at checkout.'**
  String get voucherWalletEmptyBody;

  /// No description provided for @voucherSave.
  ///
  /// In en, this message translates to:
  /// **'Save voucher'**
  String get voucherSave;

  /// No description provided for @voucherRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from my vouchers'**
  String get voucherRemove;

  /// No description provided for @voucherSaved.
  ///
  /// In en, this message translates to:
  /// **'Voucher saved'**
  String get voucherSaved;

  /// No description provided for @voucherRemoved.
  ///
  /// In en, this message translates to:
  /// **'Voucher removed'**
  String get voucherRemoved;

  /// No description provided for @voucherEnds.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String voucherEnds(String time);

  /// No description provided for @voucherEndsSoon.
  ///
  /// In en, this message translates to:
  /// **'Ends soon: {time}'**
  String voucherEndsSoon(String time);

  /// No description provided for @voucherUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Cannot be used yet'**
  String get voucherUpcoming;

  /// No description provided for @voucherUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get voucherUsed;

  /// No description provided for @voucherGone.
  ///
  /// In en, this message translates to:
  /// **'No longer available'**
  String get voucherGone;

  /// No description provided for @voucherExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get voucherExpired;

  /// No description provided for @voucherMinSpend.
  ///
  /// In en, this message translates to:
  /// **'Spend at least {amount}'**
  String voucherMinSpend(String amount);

  /// No description provided for @voucherFollowReward.
  ///
  /// In en, this message translates to:
  /// **'For following the shop'**
  String get voucherFollowReward;

  /// No description provided for @voucherWalletFull.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 50 vouchers. Remove one first.'**
  String get voucherWalletFull;

  /// No description provided for @voucherSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} with your voucher from {shop}'**
  String voucherSuggestion(String amount, String shop);

  /// No description provided for @voucherUse.
  ///
  /// In en, this message translates to:
  /// **'Use voucher'**
  String get voucherUse;

  /// No description provided for @cancelReasonQuestion.
  ///
  /// In en, this message translates to:
  /// **'Why are you cancelling? (optional)'**
  String get cancelReasonQuestion;

  /// No description provided for @cancelReasonChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Changed my mind'**
  String get cancelReasonChangedMind;

  /// No description provided for @cancelReasonWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Picked the wrong item'**
  String get cancelReasonWrongItem;

  /// No description provided for @cancelReasonWrongAddress.
  ///
  /// In en, this message translates to:
  /// **'Wrong address'**
  String get cancelReasonWrongAddress;

  /// No description provided for @cancelReasonFoundCheaper.
  ///
  /// In en, this message translates to:
  /// **'Found it cheaper'**
  String get cancelReasonFoundCheaper;

  /// No description provided for @cancelReasonShippingCost.
  ///
  /// In en, this message translates to:
  /// **'Delivery costs too much'**
  String get cancelReasonShippingCost;

  /// No description provided for @cancelReasonPaymentProblem.
  ///
  /// In en, this message translates to:
  /// **'Could not pay'**
  String get cancelReasonPaymentProblem;

  /// No description provided for @cancelReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get cancelReasonOther;

  /// No description provided for @cancelReasonExpired.
  ///
  /// In en, this message translates to:
  /// **'Not paid in time'**
  String get cancelReasonExpired;

  /// No description provided for @cancelReasonPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment refused'**
  String get cancelReasonPaymentFailed;

  /// No description provided for @cancelReasonNotGiven.
  ///
  /// In en, this message translates to:
  /// **'No reason given'**
  String get cancelReasonNotGiven;

  /// No description provided for @cancelReasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Why orders were cancelled'**
  String get cancelReasonsTitle;

  /// No description provided for @noCancelledOrdersInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No orders were cancelled in this period.'**
  String get noCancelledOrdersInPeriod;

  /// No description provided for @reviewsShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more reviews'**
  String get reviewsShowMore;

  /// No description provided for @reviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 review} other{{count} reviews}}'**
  String reviewCount(int count);

  /// No description provided for @copyProduct.
  ///
  /// In en, this message translates to:
  /// **'Copy product'**
  String get copyProduct;

  /// No description provided for @copyProductName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String copyProductName(String name);

  /// No description provided for @copyProductDone.
  ///
  /// In en, this message translates to:
  /// **'Copied. The new product is hidden and has no stock yet.'**
  String get copyProductDone;

  /// No description provided for @daysOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Days off'**
  String get daysOffTitle;

  /// No description provided for @daysOffHelp.
  ///
  /// In en, this message translates to:
  /// **'You pack nothing on these days, so delivery dates skip them. Customers can still order.'**
  String get daysOffHelp;

  /// No description provided for @daysOffAddDate.
  ///
  /// In en, this message translates to:
  /// **'Add a date'**
  String get daysOffAddDate;

  /// No description provided for @daysOffRemoveDate.
  ///
  /// In en, this message translates to:
  /// **'Remove this date'**
  String get daysOffRemoveDate;

  /// No description provided for @daysOffShown.
  ///
  /// In en, this message translates to:
  /// **'Does not pack on: {days}'**
  String daysOffShown(String days);

  /// No description provided for @chatAutoReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic answer'**
  String get chatAutoReplyTitle;

  /// No description provided for @chatAutoReplyHelp.
  ///
  /// In en, this message translates to:
  /// **'Sent when a customer writes outside your hours, on your days off or during a shop holiday, at most once in 12 hours per chat. Their message stays unread for you.'**
  String get chatAutoReplyHelp;

  /// No description provided for @chatAutoReplySwitch.
  ///
  /// In en, this message translates to:
  /// **'Answer automatically'**
  String get chatAutoReplySwitch;

  /// No description provided for @chatAutoReplyText.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get chatAutoReplyText;

  /// No description provided for @chatAutoReplyHint.
  ///
  /// In en, this message translates to:
  /// **'We are closed now and will answer tomorrow.'**
  String get chatAutoReplyHint;

  /// No description provided for @chatAutoReplyOpens.
  ///
  /// In en, this message translates to:
  /// **'Opens {time}'**
  String chatAutoReplyOpens(String time);

  /// No description provided for @chatAutoReplyCloses.
  ///
  /// In en, this message translates to:
  /// **'Closes {time}'**
  String chatAutoReplyCloses(String time);

  /// No description provided for @chatAutoReplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write the answer first.'**
  String get chatAutoReplyEmpty;

  /// No description provided for @chatAutoReplyHoursInvalid.
  ///
  /// In en, this message translates to:
  /// **'The closing time must be later than the opening time.'**
  String get chatAutoReplyHoursInvalid;

  /// No description provided for @chatAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic answer'**
  String get chatAutomatic;

  /// No description provided for @chatAutoReplySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get chatAutoReplySave;

  /// No description provided for @specifications.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get specifications;

  /// No description provided for @specificationsHelp.
  ///
  /// In en, this message translates to:
  /// **'Facts customers look for. Products can be compared by them, so use the same names for similar products.'**
  String get specificationsHelp;

  /// Names a shop can add with one tap, parted by commas without spaces
  ///
  /// In en, this message translates to:
  /// **'Material,Weight,Dimensions,Made in'**
  String get specificationSuggestions;

  /// No description provided for @specificationName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get specificationName;

  /// No description provided for @specificationValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get specificationValue;

  /// No description provided for @specificationAdd.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get specificationAdd;

  /// No description provided for @specificationRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove specification'**
  String get specificationRemove;

  /// No description provided for @specificationNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get specificationNameMissing;

  /// No description provided for @specificationNameTwice.
  ///
  /// In en, this message translates to:
  /// **'This name is already used.'**
  String get specificationNameTwice;

  /// No description provided for @specificationValueMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter a value.'**
  String get specificationValueMissing;

  /// No description provided for @sizeTable.
  ///
  /// In en, this message translates to:
  /// **'Size table'**
  String get sizeTable;

  /// No description provided for @sizeTableHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. Write the titles first, then one size per line, with commas between the cells, or paste it from a spreadsheet.'**
  String get sizeTableHelp;

  /// No description provided for @sizeTableHint.
  ///
  /// In en, this message translates to:
  /// **'Size, Chest (cm), Length (cm)\nS, 90, 66\nM, 96, 68'**
  String get sizeTableHint;

  /// No description provided for @sizeTableInvalid.
  ///
  /// In en, this message translates to:
  /// **'Every line needs the same number of cells: 2 to 8 columns, up to 30 sizes, at most 30 characters per cell.'**
  String get sizeTableInvalid;

  /// No description provided for @shopFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured products'**
  String get shopFeatured;

  /// No description provided for @shopSectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop page sections'**
  String get shopSectionsTitle;

  /// No description provided for @shopSectionsIntro.
  ///
  /// In en, this message translates to:
  /// **'Customers see the featured products first on your shop page, then your sections in this order. Hidden products and empty sections are not shown.'**
  String get shopSectionsIntro;

  /// No description provided for @shopSectionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a section'**
  String get shopSectionAdd;

  /// No description provided for @shopSectionName.
  ///
  /// In en, this message translates to:
  /// **'Section name'**
  String get shopSectionName;

  /// No description provided for @shopSectionRename.
  ///
  /// In en, this message translates to:
  /// **'Rename section'**
  String get shopSectionRename;

  /// No description provided for @shopSectionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove section'**
  String get shopSectionRemove;

  /// No description provided for @shopSectionRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Only the section goes. Its products stay in your shop.'**
  String get shopSectionRemoveBody;

  /// No description provided for @shopSectionMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get shopSectionMoveUp;

  /// No description provided for @shopSectionChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose products'**
  String get shopSectionChoose;

  /// No description provided for @shopSectionChosen.
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit} chosen'**
  String shopSectionChosen(int count, int limit);

  /// No description provided for @shopSectionHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get shopSectionHidden;

  /// No description provided for @shopSectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get shopSectionEmpty;

  /// No description provided for @shopSectionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get shopSectionSave;

  /// No description provided for @shopSectionNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get shopSectionNameMissing;

  /// No description provided for @shopSectionNameTaken.
  ///
  /// In en, this message translates to:
  /// **'Another section has this name.'**
  String get shopSectionNameTaken;

  /// No description provided for @bundlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Bundles'**
  String get bundlesTitle;

  /// No description provided for @bundlesHint.
  ///
  /// In en, this message translates to:
  /// **'Sell products together for less'**
  String get bundlesHint;

  /// No description provided for @bundlesIntro.
  ///
  /// In en, this message translates to:
  /// **'Customers who buy all the products of a bundle together pay less. The discount is yours to bear, applies by itself at checkout, and never adds to a flash sale or a quantity discount.'**
  String get bundlesIntro;

  /// No description provided for @bundleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a bundle'**
  String get bundleCreate;

  /// No description provided for @bundleName.
  ///
  /// In en, this message translates to:
  /// **'Name of the bundle'**
  String get bundleName;

  /// No description provided for @bundlePercent.
  ///
  /// In en, this message translates to:
  /// **'Discount in percent (1-90)'**
  String get bundlePercent;

  /// No description provided for @bundleProducts.
  ///
  /// In en, this message translates to:
  /// **'Choose products ({count} of 5)'**
  String bundleProducts(int count);

  /// No description provided for @bundleInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name, 1 to 90 percent and choose 2 to 5 products.'**
  String get bundleInvalid;

  /// No description provided for @bundleLimit.
  ///
  /// In en, this message translates to:
  /// **'Your shop has 20 bundles already. Remove one first.'**
  String get bundleLimit;

  /// No description provided for @bundleBroken.
  ///
  /// In en, this message translates to:
  /// **'One of its products was deleted, so nobody can buy it any more.'**
  String get bundleBroken;

  /// No description provided for @bundleRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove bundle'**
  String get bundleRemove;

  /// No description provided for @bundleRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Customers can no longer buy it. Orders already placed keep their price.'**
  String get bundleRemoveBody;

  /// No description provided for @bundleOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} (-{percent}%)'**
  String bundleOfferTitle(String name, int percent);

  /// No description provided for @bundleFromPrice.
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String bundleFromPrice(String price);

  /// No description provided for @bundleChooseOptions.
  ///
  /// In en, this message translates to:
  /// **'Add each product with the option you want to your cart. The discount comes off at checkout.'**
  String get bundleChooseOptions;

  /// No description provided for @bundleAtCheckout.
  ///
  /// In en, this message translates to:
  /// **'The discount comes off at checkout when you buy them together.'**
  String get bundleAtCheckout;

  /// No description provided for @bundleAddAll.
  ///
  /// In en, this message translates to:
  /// **'Add all to cart'**
  String get bundleAddAll;

  /// No description provided for @bundleDiscount.
  ///
  /// In en, this message translates to:
  /// **'Bundle discount'**
  String get bundleDiscount;

  /// No description provided for @bundleLineDiscount.
  ///
  /// In en, this message translates to:
  /// **'Bundle discount {amount}'**
  String bundleLineDiscount(String amount);

  /// No description provided for @pointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Loyalty points'**
  String get pointsTitle;

  /// No description provided for @pointsBalance.
  ///
  /// In en, this message translates to:
  /// **'{count} points'**
  String pointsBalance(int count);

  /// No description provided for @pointsExpiring.
  ///
  /// In en, this message translates to:
  /// **'{count} points expire on {date}'**
  String pointsExpiring(int count, String date);

  /// No description provided for @pointsOwed.
  ///
  /// In en, this message translates to:
  /// **'{count} points were already spent when their order was refunded. Your next points pay them back first.'**
  String pointsOwed(int count);

  /// No description provided for @pointsRules.
  ///
  /// In en, this message translates to:
  /// **'You get 1 point for every 100 baht you pay for products, once the 14 days for returns are over. 1 point is 1 baht off, for up to half of the products in a checkout. Points last one year.'**
  String get pointsRules;

  /// No description provided for @pointsEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned with an order'**
  String get pointsEarned;

  /// No description provided for @pointsSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent at checkout'**
  String get pointsSpent;

  /// No description provided for @pointsReleased.
  ///
  /// In en, this message translates to:
  /// **'Back from an order that was not paid'**
  String get pointsReleased;

  /// No description provided for @pointsReturned.
  ///
  /// In en, this message translates to:
  /// **'Back from a refunded order'**
  String get pointsReturned;

  /// No description provided for @pointsTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Taken back after a refund'**
  String get pointsTakenBack;

  /// No description provided for @pointsUse.
  ///
  /// In en, this message translates to:
  /// **'Use {count} points (-{count} baht)'**
  String pointsUse(int count);

  /// No description provided for @pointsUseHint.
  ///
  /// In en, this message translates to:
  /// **'1 point is 1 baht, for up to half of the products'**
  String get pointsUseHint;

  /// No description provided for @pointsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'These points can no longer be used. Check your points and try again.'**
  String get pointsUnavailable;

  /// No description provided for @expiryRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry reminders'**
  String get expiryRemindersTitle;

  /// No description provided for @expiryRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Once, before points or saved vouchers expire.'**
  String get expiryRemindersBody;

  /// No description provided for @pointsExpiringNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Points about to expire'**
  String get pointsExpiringNoticeTitle;

  /// No description provided for @pointsExpiringNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{points} of your points expire soon, the first on {day}.'**
  String pointsExpiringNoticeBody(String points, String day);

  /// No description provided for @vouchersExpiringNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Use your voucher before it ends'**
  String get vouchersExpiringNoticeTitle;

  /// No description provided for @vouchersExpiringNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{code} from {shop} ends on {day}.'**
  String vouchersExpiringNoticeBody(String code, String shop, String day);

  /// No description provided for @vouchersExpiringNoticeBodyMore.
  ///
  /// In en, this message translates to:
  /// **'{code} from {shop} ends on {day}, and {count} more end soon.'**
  String vouchersExpiringNoticeBodyMore(String code, String shop, String day, int count);

  /// No description provided for @orderReceivedButton.
  ///
  /// In en, this message translates to:
  /// **'I have received it'**
  String get orderReceivedButton;

  /// No description provided for @orderReceivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Did everything arrive?'**
  String get orderReceivedTitle;

  /// No description provided for @orderReceivedBody.
  ///
  /// In en, this message translates to:
  /// **'The order then counts as delivered: you have 14 days from now to ask for a return, and can write a review.'**
  String get orderReceivedBody;

  /// No description provided for @orderReceivedNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get orderReceivedNotYet;

  /// No description provided for @orderReceivedYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, received'**
  String get orderReceivedYes;

  /// No description provided for @orderReceivedDone.
  ///
  /// In en, this message translates to:
  /// **'Thank you. The order is delivered.'**
  String get orderReceivedDone;

  /// No description provided for @orderNotShipped.
  ///
  /// In en, this message translates to:
  /// **'The shop has not shipped this order.'**
  String get orderNotShipped;

  /// No description provided for @orderReceivedNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Order received'**
  String get orderReceivedNoticeTitle;

  /// No description provided for @orderReceivedNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'The customer confirmed that order #{order} arrived.'**
  String orderReceivedNoticeBody(String order);

  /// No description provided for @shipBy.
  ///
  /// In en, this message translates to:
  /// **'Ship by {day}'**
  String shipBy(String day);

  /// No description provided for @shipByLate.
  ///
  /// In en, this message translates to:
  /// **'Should have been shipped by {day}'**
  String shipByLate(String day);

  /// No description provided for @shipDueNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders to ship today'**
  String get shipDueNoticeTitle;

  /// No description provided for @shipDueNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order should be shipped by today.} other{{count} orders should be shipped by today.}}'**
  String shipDueNoticeBody(int count);

  /// No description provided for @orderLateNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your order is taking longer'**
  String get orderLateNoticeTitle;

  /// No description provided for @orderLateNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{shop} has not shipped order #{order} yet. You can ask the shop in a chat.'**
  String orderLateNoticeBody(String shop, String order);

  /// No description provided for @changeProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'Change several products'**
  String get changeProductsTitle;

  /// No description provided for @changeProductsAll.
  ///
  /// In en, this message translates to:
  /// **'Select all {count} shown'**
  String changeProductsAll(int count);

  /// No description provided for @changeProductsMove.
  ///
  /// In en, this message translates to:
  /// **'Change category'**
  String get changeProductsMove;

  /// No description provided for @changeProductsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{They were like that already.} =1{1 product changed.} other{{count} products changed.}}'**
  String changeProductsDone(int count);

  /// No description provided for @wishlistShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share wishlist'**
  String get wishlistShareTitle;

  /// No description provided for @wishlistShareExplain.
  ///
  /// In en, this message translates to:
  /// **'Make a link to the products on your wishlist. Anyone with the link can see them, and what you add later. Your name and email are never shown.'**
  String get wishlistShareExplain;

  /// No description provided for @wishlistShareOn.
  ///
  /// In en, this message translates to:
  /// **'Your wishlist is shared. Anyone with the link sees the products on it, never your name or email. After you stop sharing, the link never works again.'**
  String get wishlistShareOn;

  /// No description provided for @wishlistShareStart.
  ///
  /// In en, this message translates to:
  /// **'Make a link and share'**
  String get wishlistShareStart;

  /// No description provided for @wishlistShareSend.
  ///
  /// In en, this message translates to:
  /// **'Send the link'**
  String get wishlistShareSend;

  /// No description provided for @wishlistShareStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get wishlistShareStop;

  /// No description provided for @wishlistShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Take a look at this wishlist'**
  String get wishlistShareMessage;

  /// No description provided for @sharedWishlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared wishlist'**
  String get sharedWishlistTitle;

  /// No description provided for @sharedWishlistGone.
  ///
  /// In en, this message translates to:
  /// **'This wishlist is no longer shared'**
  String get sharedWishlistGone;

  /// No description provided for @sharedWishlistGoneBody.
  ///
  /// In en, this message translates to:
  /// **'Ask the person who sent you the link for a new one.'**
  String get sharedWishlistGoneBody;

  /// No description provided for @sharedWishlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this wishlist yet'**
  String get sharedWishlistEmpty;

  /// No description provided for @sharedWishlistEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Products show here as soon as they are added.'**
  String get sharedWishlistEmptyBody;

  /// No description provided for @cancelReasonOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get cancelReasonOutOfStock;

  /// No description provided for @cancelReasonCannotDeliver.
  ///
  /// In en, this message translates to:
  /// **'The shop cannot deliver it'**
  String get cancelReasonCannotDeliver;

  /// No description provided for @cancelReasonWrongPrice.
  ///
  /// In en, this message translates to:
  /// **'The price was wrong'**
  String get cancelReasonWrongPrice;

  /// No description provided for @cancelReasonCustomerAsked.
  ///
  /// In en, this message translates to:
  /// **'The customer asked for it'**
  String get cancelReasonCustomerAsked;

  /// No description provided for @shopCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The customer gets back everything they paid, and the products go back into your stock. This cannot be undone.'**
  String get shopCancelBody;

  /// No description provided for @shopCancelQuestion.
  ///
  /// In en, this message translates to:
  /// **'Why? The customer will see it.'**
  String get shopCancelQuestion;

  /// No description provided for @shopCancelStockHint.
  ///
  /// In en, this message translates to:
  /// **'The stock count goes up again. Correct it afterwards if you have none left.'**
  String get shopCancelStockHint;

  /// No description provided for @shopCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel and refund'**
  String get shopCancelConfirm;

  /// No description provided for @orderCancelClosed.
  ///
  /// In en, this message translates to:
  /// **'Only a paid order that is not shipped yet can be cancelled.'**
  String get orderCancelClosed;

  /// No description provided for @orderCancelledNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'The shop cancelled your order'**
  String get orderCancelledNoticeTitle;

  /// No description provided for @orderCancelledNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{shop} cancelled order #{order}. You get back everything you paid for it.'**
  String orderCancelledNoticeBody(String shop, String order);

  /// No description provided for @shopCancelWhich.
  ///
  /// In en, this message translates to:
  /// **'Which products?'**
  String get shopCancelWhich;

  /// No description provided for @shopCancelSomeBody.
  ///
  /// In en, this message translates to:
  /// **'The customer gets back what they paid for these products, and the products go back into your stock. Ship the rest as usual. This cannot be undone.'**
  String get shopCancelSomeBody;

  /// No description provided for @orderPartCancelledNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'The shop cancelled a part of your order'**
  String get orderPartCancelledNoticeTitle;

  /// No description provided for @orderPartCancelledNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'{shop} cancelled some products of order #{order}. You get back what you paid for them; the rest is still coming.'**
  String orderPartCancelledNoticeBody(String shop, String order);

  /// No description provided for @orderSplitFrom.
  ///
  /// In en, this message translates to:
  /// **'Bought in order #{order}'**
  String orderSplitFrom(String order);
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
    'that was used.',
  );
}
