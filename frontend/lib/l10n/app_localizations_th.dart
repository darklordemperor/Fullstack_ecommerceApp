// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get insufficientStock => 'สินค้าในสต็อกไม่เพียงพอ กรุณาลดจำนวนแล้วลองอีกครั้ง';

  @override
  String get increaseQuantity => 'เพิ่มจำนวน';

  @override
  String get decreaseQuantity => 'ลดจำนวน';

  @override
  String get appTitle => 'ShopApp';

  @override
  String get settings => 'การตั้งค่า';

  @override
  String get theme => 'ธีม';

  @override
  String get language => 'ภาษา';

  @override
  String get light => 'สว่าง';

  @override
  String get dark => 'มืด';

  @override
  String get english => 'อังกฤษ';

  @override
  String get thai => 'ไทย';

  @override
  String get search => 'ค้นหา';

  @override
  String get refresh => 'รีเฟรช';

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get delete => 'ลบ';

  @override
  String get adminDashboard => 'แดชบอร์ดแอดมิน';

  @override
  String get sellerDashboard => 'แดชบอร์ดผู้ขาย';

  @override
  String get users => 'ผู้ใช้';

  @override
  String get products => 'สินค้า';

  @override
  String get orders => 'คำสั่งซื้อ';

  @override
  String get noResults => 'ไม่พบผลลัพธ์ที่ตรงกัน';

  @override
  String get deleteProductTitle => 'ลบสินค้านี้หรือไม่';

  @override
  String get deleteProductMessage => 'สินค้านี้จะถูกนำออกจากร้านค้าและไม่สามารถกู้คืนได้';

  @override
  String get banUserTitle => 'แบนผู้ใช้นี้หรือไม่';

  @override
  String get banUserMessage => 'ผู้ใช้จะไม่สามารถใช้งานมาร์เก็ตเพลสได้จนกว่าแอดมินจะปลดแบน';

  @override
  String get unbanUserTitle => 'ปลดแบนผู้ใช้นี้หรือไม่';

  @override
  String get unbanUserMessage => 'ผู้ใช้จะกลับมาใช้งานมาร์เก็ตเพลสได้อีกครั้ง';

  @override
  String get stockReservation => 'การจองสต็อก';

  @override
  String reservationStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(
      status,
      {
        'reserved': 'จองแล้ว',
        'committed': 'ยืนยันแล้ว',
        'released': 'คืนสต็อกแล้ว',
        'mixed': 'อัปเดตบางส่วน',
        'unavailable': 'ไม่พร้อมใช้งาน',
        'other': 'ไม่ทราบสถานะ',
      },
    );
    return '$_temp0';
  }

  @override
  String reservationExpiresAt(String time) {
    return 'จองไว้จนถึง $time';
  }

  @override
  String reservationTimeRemaining(String time) {
    return 'เวลาที่เหลือ: $time';
  }

  @override
  String get reservationExpiredRefreshing => 'การจองหมดเวลา — กำลังตรวจสอบสถานะการชำระเงิน…';

  @override
  String reservationLineStatus(int quantity, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      quantity,
      locale: localeName,
      other: '$quantity รายการ · $status',
      one: '1 รายการ · $status',
    );
    return '$_temp0';
  }

  @override
  String get noInventoryMovements => 'ยังไม่มีความเคลื่อนไหวของสต็อก';

  @override
  String get inventoryMovementEmptyMessage =>
      'การจอง การคืนสต็อก และการยืนยันการชำระเงินจะแสดงที่นี่';

  @override
  String inventoryMovementType(String type) {
    String _temp0 = intl.Intl.selectLogic(
      type,
      {
        'reserved': 'จองสต็อก',
        'committed': 'ยืนยันการชำระเงิน',
        'released': 'คืนสต็อก',
        'other': 'อัปเดตสต็อก',
      },
    );
    return '$_temp0';
  }

  @override
  String inventoryDelta(String delta) {
    return 'การเปลี่ยนแปลงสต็อกพร้อมขาย $delta';
  }
}
