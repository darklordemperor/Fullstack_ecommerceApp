// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get privacyPolicyTitle => 'นโยบายความเป็นส่วนตัว';

  @override
  String privacyPolicyVersionLabel(String version) {
    return 'ฉบับวันที่ $version';
  }

  @override
  String get privacyPolicyDraftNotice =>
      'ข้อความฉบับร่าง: ผู้ให้บริการต้องแทนที่ด้วยนโยบายความเป็นส่วนตัวที่ผ่านการตรวจสอบแล้วก่อนเปิดใช้งานจริง';

  @override
  String get privacyPolicyCollectTitle => 'ข้อมูลที่เราเก็บ';

  @override
  String get privacyPolicyCollectBody =>
      'ชื่อ อายุ เพศ อีเมล รูปโปรไฟล์ ที่อยู่จัดส่งและเบอร์โทร คำสั่งซื้อ รีวิว รายการโปรด ร้านที่ติดตาม ข้อความถึงฝ่ายบริการลูกค้า และสินค้าที่คุณเปิดดู';

  @override
  String get privacyPolicyUseTitle => 'เราใช้ข้อมูลเพื่ออะไร';

  @override
  String get privacyPolicyUseBody =>
      'เพื่อดูแลบัญชีของคุณ จัดส่งคำสั่งซื้อ รับชำระเงินผ่านผู้ให้บริการชำระเงิน ดำเนินการคืนเงินและบริการลูกค้า และรักษาความปลอดภัยของตลาด ข้อความการตลาดจะส่งเมื่อคุณยินยอมเท่านั้น';

  @override
  String get privacyPolicyShareTitle => 'ใครเห็นข้อมูลของคุณ';

  @override
  String get privacyPolicyShareBody =>
      'ผู้ขายเห็นชื่อ ที่อยู่ และเบอร์โทรที่จำเป็นต่อการจัดส่งคำสั่งซื้อ รีวิวจะแสดงชื่อของคุณ เราไม่ขายข้อมูลของคุณ';

  @override
  String get privacyPolicyRightsTitle => 'สิทธิ์ของคุณ';

  @override
  String get privacyPolicyRightsBody =>
      'คุณดูและแก้ไขโปรไฟล์ ดาวน์โหลดสำเนาข้อมูล ถอนความยินยอมด้านการตลาด และลบบัญชีได้ที่ โปรไฟล์ > ความเป็นส่วนตัวและข้อมูล';

  @override
  String get registerAcceptPrivacy => 'ฉันได้อ่านและยอมรับนโยบายความเป็นส่วนตัว';

  @override
  String get registerAcceptPrivacyRequired => 'กรุณายอมรับนโยบายความเป็นส่วนตัวเพื่อสร้างบัญชี';

  @override
  String get registerMarketingOptIn => 'รับโปรโมชันและข่าวสาร (ไม่บังคับ)';

  @override
  String get readPrivacyPolicy => 'อ่านนโยบายความเป็นส่วนตัว';

  @override
  String get privacyPolicyOutdated =>
      'นโยบายความเป็นส่วนตัวมีการอัปเดต กรุณาอัปเดตแอปแล้วลองอีกครั้ง';

  @override
  String get privacySettingsTitle => 'ความเป็นส่วนตัวและข้อมูล';

  @override
  String privacyPolicyAccepted(String version) {
    return 'คุณยอมรับนโยบายความเป็นส่วนตัวแล้ว (ฉบับวันที่ $version)';
  }

  @override
  String get privacyPolicyNeedsAcceptance => 'กรุณาอ่านและยอมรับนโยบายความเป็นส่วนตัวฉบับปัจจุบัน';

  @override
  String get acceptPrivacyPolicy => 'ยอมรับนโยบายความเป็นส่วนตัว';

  @override
  String get marketingConsentTitle => 'โปรโมชันและข่าวสาร';

  @override
  String get marketingConsentBody =>
      'ข้อเสนอและข่าวสารของตลาดทางอีเมลและการแจ้งเตือน ปิดได้ทุกเมื่อ';

  @override
  String get marketingConsentSaved => 'บันทึกตัวเลือกของคุณแล้ว';

  @override
  String get exportDataTitle => 'ดาวน์โหลดข้อมูลของฉัน';

  @override
  String get exportDataBody =>
      'ไฟล์ JSON ที่มีโปรไฟล์ ที่อยู่ คำสั่งซื้อ การคืนเงิน ข้อความถึงฝ่ายบริการลูกค้า รีวิว รายการโปรด ร้านที่ติดตาม และการแจ้งเตือนของคุณ';

  @override
  String get exportDataFailed => 'เตรียมข้อมูลของคุณไม่สำเร็จ กรุณาลองอีกครั้ง';

  @override
  String get privacySettingsLoadFailed => 'โหลดการตั้งค่าความเป็นส่วนตัวไม่สำเร็จ';

  @override
  String get retry => 'ลองอีกครั้ง';

  @override
  String get insufficientStock => 'สินค้าในสต็อกไม่เพียงพอ กรุณาลดจำนวนแล้วลองอีกครั้ง';

  @override
  String get deleteAccountTitle => 'ลบบัญชี';

  @override
  String get deleteAccountIntro => 'การลบบัญชีไม่สามารถย้อนกลับได้';

  @override
  String get deleteAccountErased =>
      'ข้อมูลโปรไฟล์ ที่อยู่ที่บันทึกไว้ ตะกร้า รายการโปรด ร้านที่ติดตาม และการแจ้งเตือนจะถูกลบ และทุกอุปกรณ์จะออกจากระบบ';

  @override
  String get deleteAccountKept =>
      'คำสั่งซื้อและรีวิวที่ผ่านมาจะถูกเก็บไว้เพื่อการบัญชีและผู้ซื้อคนอื่น โดยแสดงเป็น \"Deleted user\" และไม่มีเบอร์โทรของคุณ';

  @override
  String get deleteAccountBlockers =>
      'ลบบัญชีไม่ได้หากยังมีคำสั่งซื้อที่รอชำระเงิน กำลังเตรียมหรือกำลังจัดส่ง หรือมีคำขอคืนเงินที่ยังดำเนินการอยู่';

  @override
  String get deleteAccountPasswordLabel => 'รหัสผ่าน';

  @override
  String get deleteAccountConfirm => 'ฉันเข้าใจว่าการลบนี้ไม่สามารถย้อนกลับได้';

  @override
  String get deleteAccountSubmit => 'ลบบัญชีของฉัน';

  @override
  String get accountDeleted => 'ลบบัญชีของคุณแล้ว';

  @override
  String get deleteAccountOpenActivity => 'กรุณาจัดการคำสั่งซื้อและคำขอคืนเงินที่ยังค้างอยู่ก่อน';

  @override
  String get deleteAccountSeller => 'บัญชีผู้ขายต้องปิดผ่านฝ่ายบริการลูกค้า กรุณาติดต่อเรา';

  @override
  String get deleteAccountAdmin => 'ไม่สามารถลบบัญชีผู้ดูแลระบบจากแอปได้';

  @override
  String get passwordIncorrect => 'รหัสผ่านไม่ถูกต้อง';

  @override
  String get forgotPasswordLink => 'ลืมรหัสผ่าน?';

  @override
  String get forgotPasswordTitle => 'รีเซ็ตรหัสผ่าน';

  @override
  String get forgotPasswordIntro => 'กรอกอีเมลของบัญชี แล้วเราจะส่งรหัส 6 หลักให้';

  @override
  String get emailLabel => 'อีเมล';

  @override
  String get emailInvalid => 'กรอกอีเมลให้ถูกต้อง';

  @override
  String get sendCode => 'ส่งรหัส';

  @override
  String get resendCode => 'ส่งรหัสอีกครั้ง';

  @override
  String resendCodeIn(int seconds) {
    return 'ส่งอีกครั้งได้ใน $seconds วินาที';
  }

  @override
  String codeSentTo(String email) {
    return 'หาก $email มีบัญชีอยู่ รหัสกำลังถูกส่งไป ใช้ได้ภายใน 10 นาที';
  }

  @override
  String get codeLabel => 'รหัส 6 หลัก';

  @override
  String get codeInvalid => 'กรอกรหัส 6 หลัก';

  @override
  String get codeIncorrect => 'รหัสไม่ถูกต้องหรือหมดอายุ ขอรหัสใหม่หากจำเป็น';

  @override
  String get codeRecentlySent => 'เพิ่งส่งรหัสไป กรุณารอ 1 นาทีก่อนขอใหม่';

  @override
  String get changeEmail => 'เปลี่ยนอีเมล';

  @override
  String get passwordResetDone => 'รีเซ็ตรหัสผ่านแล้ว กรุณาเข้าสู่ระบบด้วยรหัสผ่านใหม่';

  @override
  String get verifyEmailTitle => 'ยืนยันอีเมล';

  @override
  String verifyEmailIntro(String email) {
    return 'เราจะส่งรหัส 6 หลักไปที่ $email';
  }

  @override
  String get verifyEmailSent => 'ส่งรหัสแล้ว กรุณาตรวจสอบกล่องจดหมาย';

  @override
  String get verifyEmailSubmit => 'ยืนยัน';

  @override
  String get emailVerifiedDone => 'ยืนยันอีเมลแล้ว';

  @override
  String get emailNotVerified => 'ยังไม่ได้ยืนยันอีเมล';

  @override
  String get verifyEmailAction => 'ยืนยันตอนนี้';

  @override
  String get sellerApplyNeedsVerifiedEmail => 'กรุณายืนยันอีเมลก่อนสมัครเป็นผู้ขาย';

  @override
  String get addressBookTitle => 'ที่อยู่จัดส่ง';

  @override
  String get addressAdd => 'เพิ่มที่อยู่';

  @override
  String get addressNewTitle => 'ที่อยู่ใหม่';

  @override
  String get addressEditTitle => 'แก้ไขที่อยู่';

  @override
  String get addressEmptyTitle => 'ยังไม่มีที่อยู่ที่บันทึกไว้';

  @override
  String get addressEmptyMessage => 'เพิ่มที่อยู่จัดส่งเพื่อสั่งซื้อได้รวดเร็วขึ้น';

  @override
  String get addressDefaultBadge => 'ค่าเริ่มต้น';

  @override
  String get addressNeedsReview => 'กรุณาเพิ่มเบอร์โทรและรายละเอียดที่อยู่ให้ครบ';

  @override
  String get addressComplete => 'กรอกให้ครบ';

  @override
  String get addressSetDefault => 'ตั้งเป็นค่าเริ่มต้น';

  @override
  String get addressEdit => 'แก้ไข';

  @override
  String get addressDelete => 'ลบ';

  @override
  String get addressDeleteConfirmTitle => 'ลบที่อยู่นี้หรือไม่?';

  @override
  String get addressDeleteConfirmMessage => 'คำสั่งซื้อที่สั่งไปแล้วจะยังใช้ที่อยู่เดิม';

  @override
  String get addressCancel => 'ยกเลิก';

  @override
  String get addressDeleted => 'ลบที่อยู่แล้ว';

  @override
  String get addressSaved => 'บันทึกที่อยู่แล้ว';

  @override
  String get addressSave => 'บันทึกที่อยู่';

  @override
  String get addressActions => 'ตัวเลือกที่อยู่';

  @override
  String get addressRecipientLabel => 'ชื่อผู้รับ';

  @override
  String get addressPhoneLabel => 'เบอร์โทรศัพท์';

  @override
  String get addressPhoneHint => 'เช่น 0812345678';

  @override
  String get addressLine1Label => 'บ้านเลขที่ อาคาร ถนน';

  @override
  String get addressLine2Label => 'รายละเอียดเพิ่มเติม (ไม่บังคับ)';

  @override
  String get addressSubdistrictLabel => 'แขวง/ตำบล';

  @override
  String get addressDistrictLabel => 'เขต/อำเภอ';

  @override
  String get addressProvinceLabel => 'จังหวัด';

  @override
  String get addressPostalCodeLabel => 'รหัสไปรษณีย์';

  @override
  String get addressMakeDefaultLabel => 'ใช้เป็นที่อยู่เริ่มต้น';

  @override
  String get addressRequiredError => 'จำเป็นต้องกรอก';

  @override
  String get addressPhoneError => 'กรอกเบอร์โทรไทย เช่น 0812345678';

  @override
  String get addressPostalCodeError => 'กรอกรหัสไปรษณีย์ 5 หลัก';

  @override
  String get addressBookFull => 'บันทึกที่อยู่ได้สูงสุด 10 รายการ';

  @override
  String get addressRetry => 'ลองอีกครั้ง';

  @override
  String get checkoutDeliverTo => 'จัดส่งถึง';

  @override
  String get checkoutChangeAddress => 'เปลี่ยน';

  @override
  String get checkoutChooseAddress => 'เลือกที่อยู่จัดส่ง';

  @override
  String get checkoutManageAddresses => 'จัดการที่อยู่';

  @override
  String get checkoutAddressRequired => 'กรุณาเพิ่มที่อยู่จัดส่งก่อนสั่งซื้อ';

  @override
  String get checkoutLegacyAddressHint =>
      'บันทึกเป็นที่อยู่แบบเต็มพร้อมเบอร์โทร เพื่อการจัดส่งที่ราบรื่นขึ้น';

  @override
  String get orderShipTo => 'จัดส่งถึง';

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
  String get changePasswordTitle => 'เปลี่ยนรหัสผ่าน';

  @override
  String get changePasswordIntro => 'เมื่อเปลี่ยนรหัสผ่าน อุปกรณ์อื่นทั้งหมดจะถูกออกจากระบบ';

  @override
  String get currentPasswordLabel => 'รหัสผ่านปัจจุบัน';

  @override
  String get newPasswordLabel => 'รหัสผ่านใหม่';

  @override
  String get confirmNewPasswordLabel => 'ยืนยันรหัสผ่านใหม่';

  @override
  String get passwordPolicyHint => 'อย่างน้อย 8 ตัวอักษร มีทั้งตัวอักษรและตัวเลข';

  @override
  String get passwordPolicyError => 'ใช้อย่างน้อย 8 ตัวอักษร และต้องมีทั้งตัวอักษรและตัวเลข';

  @override
  String get currentPasswordRequired => 'กรุณากรอกรหัสผ่านปัจจุบัน';

  @override
  String get currentPasswordIncorrect => 'รหัสผ่านปัจจุบันไม่ถูกต้อง';

  @override
  String get passwordUnchanged => 'กรุณาใช้รหัสผ่านที่ต่างจากรหัสผ่านปัจจุบัน';

  @override
  String get passwordsMustMatch => 'รหัสผ่านต้องตรงกัน';

  @override
  String get passwordChanged => 'เปลี่ยนรหัสผ่านแล้ว อุปกรณ์อื่นถูกออกจากระบบเรียบร้อย';

  @override
  String get showPassword => 'แสดงรหัสผ่าน';

  @override
  String get hidePassword => 'ซ่อนรหัสผ่าน';

  @override
  String inventoryDelta(String delta) {
    return 'การเปลี่ยนแปลงสต็อกพร้อมขาย $delta';
  }

  @override
  String get unpaidOrderTitle => 'ชำระเงินให้เสร็จ';

  @override
  String get unpaidOrderBody => 'ชำระเงินก่อนการจองสินค้าหมดเวลา หรือยกเลิกเพื่อคืนสินค้าที่จองไว้';

  @override
  String get payAgainButton => 'ชำระเงินตอนนี้';

  @override
  String get cancelOrderButton => 'ยกเลิกคำสั่งซื้อ';

  @override
  String get cancelOrderConfirmTitle => 'ยกเลิกคำสั่งซื้อนี้ใช่ไหม';

  @override
  String get cancelOrderConfirmBody => 'สินค้าที่จองไว้จะกลับไปวางขาย และคูปองที่ใช้จะได้คืน';

  @override
  String cancelOrderConfirmMultiple(int count) {
    return 'การสั่งซื้อครั้งนี้มีคำสั่งซื้อจาก $count ร้าน ทุกคำสั่งซื้อจะถูกยกเลิกพร้อมกัน';
  }

  @override
  String get cancelOrderKeep => 'เก็บคำสั่งซื้อไว้';

  @override
  String ordersCancelled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ยกเลิกคำสั่งซื้อแล้ว $count รายการ',
      one: 'ยกเลิกคำสั่งซื้อแล้ว',
    );
    return '$_temp0';
  }

  @override
  String get payAgainSucceeded => 'ส่งการชำระเงินแล้ว หน้านี้จะอัปเดตเมื่อยืนยันเสร็จ';

  @override
  String get payAgainSheetClosed => 'ยังไม่ได้ชำระเงิน คุณชำระได้อีกครั้งก่อนการจองหมดเวลา';

  @override
  String get orderNotPending => 'คำสั่งซื้อนี้ไม่ได้รอชำระเงินแล้ว ระบบอัปเดตข้อมูลให้แล้ว';

  @override
  String get paymentInProgress =>
      'การชำระเงินของคุณกำลังดำเนินการอยู่ จึงยกเลิกคำสั่งซื้อไม่ได้ กรุณาตรวจสอบอีกครั้งในอีกสักครู่';

  @override
  String get reservationExpiredCancelled => 'การจองหมดเวลาและคำสั่งซื้อถูกยกเลิกแล้ว';
}
