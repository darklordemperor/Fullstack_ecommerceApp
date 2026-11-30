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
  String inventoryDelta(String delta) {
    return 'Available stock change $delta';
  }
}
