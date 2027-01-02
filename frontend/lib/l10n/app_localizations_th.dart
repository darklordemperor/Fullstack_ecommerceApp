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
      'ชื่อ อายุ เพศ อีเมล รูปโปรไฟล์ ที่อยู่จัดส่งและเบอร์โทร คำสั่งซื้อและข้อความถึงร้าน คูปองที่บันทึกไว้ คะแนนสะสม การคืนสินค้าและรูปที่แนบ รีวิวและรูปในรีวิว คำถาม แชทกับร้านค้าและรูปในแชท การรายงานเนื้อหา รายการโปรด ร้านที่ติดตาม ข้อความและรูปที่ส่งถึงฝ่ายบริการลูกค้า สินค้าที่คุณเปิดดู ภาษาของแอปขณะสั่งซื้อ อุปกรณ์ที่คุณใช้เข้าสู่ระบบ (รุ่นหรือเบราว์เซอร์ และเวลา) งานที่คุณทำให้ร้านค้า และรหัสอุปกรณ์สำหรับส่งการแจ้งเตือน';

  @override
  String get privacyPolicyUseTitle => 'เราใช้ข้อมูลเพื่ออะไร';

  @override
  String get privacyPolicyUseBody =>
      'เพื่อดูแลบัญชีของคุณ จัดส่งคำสั่งซื้อ รับชำระเงินผ่านผู้ให้บริการชำระเงิน ดำเนินการคืนเงิน คืนสินค้า และบริการลูกค้า และรักษาความปลอดภัยของตลาด เราแนะนำสินค้าจากสินค้าที่คุณเปิดดูหรือบันทึกไว้ และจากสินค้าที่ลูกค้าหลายคนซื้อด้วยกัน โดยใช้ข้อมูลภายในตลาดนี้เท่านั้น เมื่อชำระเงินเราจะแนะนำคูปองที่คุณบันทึกไว้ซึ่งลดได้มากที่สุด คำสั่งซื้อที่ชำระเงินแล้วทำให้คุณได้คะแนนสะสม เราส่งอีเมลเกี่ยวกับคำสั่งซื้อและแจ้งเตือนบนอุปกรณ์ของคุณ ซึ่งปิดได้ที่หน้าการแจ้งเตือน หลังได้รับสินค้าไม่กี่วัน เราจะเตือนให้รีวิวหนึ่งครั้ง ซึ่งปิดได้ที่หน้าเดียวกัน หากคุณทิ้งสินค้าไว้ในตะกร้าหลายวัน เราจะเตือนหนึ่งครั้ง ซึ่งปิดได้ที่หน้านั้นด้วย ก่อนคะแนนสะสมหรือคูปองที่บันทึกไว้หมดอายุ เราจะเตือนหนึ่งครั้ง ซึ่งปิดได้ที่หน้านั้นเช่นกัน ร้านที่คุณติดตามส่งข่าวสารสั้น ๆ ถึงคุณได้ไม่เกินร้านละสองข้อความต่อสัปดาห์ ซึ่งปิดได้ที่หน้านั้นเช่นกัน เมื่อคุณเปลี่ยนอีเมล เราจะส่งรหัสไปที่อีเมลใหม่และแจ้งไปที่อีเมลเดิม เมื่อมีอุปกรณ์ใหม่เข้าสู่ระบบบัญชีของคุณ เราจะแจ้งในแอปทุกครั้ง และทางอีเมลหากยืนยันอีเมลแล้ว แอปเก็บหน้าที่คุณเปิดไว้ในอุปกรณ์เพื่อแสดงเมื่อไม่มีอินเทอร์เน็ต จนกว่าคุณจะออกจากระบบ ข้อความการตลาดจะส่งเมื่อคุณยินยอมเท่านั้น';

  @override
  String get privacyPolicyShareTitle => 'ใครเห็นข้อมูลของคุณ';

  @override
  String get privacyPolicyShareBody =>
      'ผู้ขายและพนักงานที่ผู้ขายอนุญาตเห็นชื่อ ที่อยู่ และเบอร์โทรที่จำเป็นต่อการจัดส่งคำสั่งซื้อ ข้อความที่คุณฝากถึงร้าน รวมถึงข้อความและรูปที่คุณส่งในแชท ผู้ที่มีลิงก์ของรูปสามารถเปิดดูรูปนั้นได้ หากคุณแชร์รายการโปรดด้วยลิงก์ ทุกคนที่มีลิงก์จะเห็นสินค้าในรายการ แต่ไม่เห็นชื่อของคุณ หากคุณทำงานให้ร้านค้า เจ้าของร้านจะเห็นชื่อ อีเมล และสิ่งที่คุณทำให้ร้านเป็นเวลา 90 วัน รีวิวและคำถามจะแสดงชื่อของคุณ หากมีการรายงานข้อความแชท ทีมงานจะเห็นเฉพาะข้อความนั้นและรูปในข้อความ เราไม่ขายข้อมูลของคุณ';

  @override
  String get privacyPolicyRightsTitle => 'สิทธิ์ของคุณ';

  @override
  String get privacyPolicyRightsBody =>
      'คุณดูและแก้ไขโปรไฟล์ ดาวน์โหลดสำเนาข้อมูล ถอนความยินยอมด้านการตลาด และลบบัญชีได้ที่ โปรไฟล์ > ความเป็นส่วนตัวและข้อมูล และออกจากระบบอุปกรณ์ของคุณได้ที่ โปรไฟล์ > อุปกรณ์ที่เข้าสู่ระบบ';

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
      'ข้อมูลโปรไฟล์ ที่อยู่ที่บันทึกไว้ ตะกร้า รายการโปรด ร้านที่ติดตาม ข้อความถึงฝ่ายบริการลูกค้า และการแจ้งเตือนจะถูกลบ และทุกอุปกรณ์จะออกจากระบบ';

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
    String _temp0 = intl.Intl.selectLogic(status, {
      'reserved': 'จองแล้ว',
      'committed': 'ยืนยันแล้ว',
      'released': 'คืนสต็อกแล้ว',
      'mixed': 'อัปเดตบางส่วน',
      'unavailable': 'ไม่พร้อมใช้งาน',
      'other': 'ไม่ทราบสถานะ',
    });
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
    String _temp0 = intl.Intl.selectLogic(type, {
      'reserved': 'จองสต็อก',
      'committed': 'ยืนยันการชำระเงิน',
      'released': 'คืนสต็อก',
      'other': 'อัปเดตสต็อก',
    });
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
      'การชำระเงินของคุณกำลังดำเนินการอยู่ คำสั่งซื้อนี้จะอัปเดตเมื่อชำระเสร็จ';

  @override
  String get reservationExpiredCancelled => 'การจองหมดเวลาและคำสั่งซื้อถูกยกเลิกแล้ว';

  @override
  String get imageTooLarge => 'รูปใหญ่เกินไป กรุณาเลือกรูปที่เล็กกว่า 10 MB';

  @override
  String get imageUploading => 'กำลังอัปโหลดรูป…';

  @override
  String get imageUploadFailed => 'อัปโหลดรูปไม่สำเร็จ กรุณาลองอีกครั้ง';

  @override
  String get shippingLabel => 'ค่าจัดส่ง';

  @override
  String get shippingFree => 'ฟรี';

  @override
  String get shippingCalculating => 'กำลังคำนวณ…';

  @override
  String get shippingFeeField => 'ค่าจัดส่งต่อคำสั่งซื้อ (บาท)';

  @override
  String get shippingFeeHelp => '0 คือส่งฟรี คิดครั้งเดียวต่อคำสั่งซื้อจากร้านของคุณ';

  @override
  String get freeShippingMinField => 'ส่งฟรีเมื่อซื้อครบ (บาท)';

  @override
  String get freeShippingMinHelp =>
      'คำสั่งซื้อที่มียอดสินค้าถึงจำนวนนี้จะส่งฟรี ใส่ 0 หากต้องการคิดค่าส่งเสมอ';

  @override
  String get shippingFeeInvalid => 'ใส่ 0 ถึง 1,000 บาท';

  @override
  String get freeShippingMinInvalid => 'ใส่ 0 ถึง 1,000,000 บาท';

  @override
  String get orderTimelineTitle => 'สถานะคำสั่งซื้อ';

  @override
  String get orderTimelinePlaced => 'สั่งซื้อแล้ว';

  @override
  String get orderTimelinePaid => 'ยืนยันการชำระเงินแล้ว';

  @override
  String get orderTimelineProcessing => 'ร้านกำลังเตรียมสินค้า';

  @override
  String get orderTimelineShipped => 'จัดส่งแล้ว';

  @override
  String get orderTimelineDelivered => 'ได้รับสินค้าแล้ว';

  @override
  String get orderTimelineCancelled => 'ยกเลิกแล้ว';

  @override
  String get orderTimelineRefunded => 'คืนเงินแล้ว';

  @override
  String get orderTimelineDone => 'เสร็จแล้ว';

  @override
  String get orderTimelineWaiting => 'ยังไม่ถึงขั้นนี้';

  @override
  String get copyTrackingNumber => 'คัดลอกเลขพัสดุ';

  @override
  String get trackingCopied => 'คัดลอกเลขพัสดุแล้ว';

  @override
  String get sellerShipTo => 'ส่งถึง';

  @override
  String get copyDeliveryDetails => 'คัดลอกข้อมูลจัดส่ง';

  @override
  String get deliveryDetailsCopied => 'คัดลอกข้อมูลจัดส่งแล้ว';

  @override
  String get revenue => 'รายได้';

  @override
  String get approveSeller => 'อนุมัติผู้ขาย';

  @override
  String get unbanUser => 'ปลดแบนผู้ใช้';

  @override
  String get banUser => 'แบนผู้ใช้';

  @override
  String get tryAnotherSearchOrPullDown => 'ลองค้นหาคำอื่นหรือดึงลงเพื่อรีเฟรช';

  @override
  String get unban => 'ปลดแบน';

  @override
  String get ban => 'แบน';

  @override
  String get welcomeBack => 'ยินดีต้อนรับกลับ';

  @override
  String get signInToContinueShopping => 'เข้าสู่ระบบเพื่อเลือกซื้อสินค้าต่อ';

  @override
  String get email => 'อีเมล';

  @override
  String get required => 'จำเป็นต้องกรอก';

  @override
  String get password => 'รหัสผ่าน';

  @override
  String get signingIn => 'กำลังเข้าสู่ระบบ...';

  @override
  String get twoFactorCode => 'รหัสจากแอปยืนยันตัวตนหรือรหัสกู้คืน';

  @override
  String get twoFactorCodeHelp => 'บัญชีของคุณเปิดใช้การเข้าสู่ระบบสองขั้นตอน';

  @override
  String get twoFactorCodeInvalid => 'รหัสไม่ถูกต้องหรือถูกใช้ไปแล้ว โปรดรอรหัสถัดไป';

  @override
  String get login => 'เข้าสู่ระบบ';

  @override
  String get donTHaveAnAccountRegister => 'ยังไม่มีบัญชี? สมัครสมาชิก';

  @override
  String get createAccount => 'สร้างบัญชี';

  @override
  String get buyerAccount => 'บัญชีผู้ซื้อ';

  @override
  String get createYourShoppingProfile => 'สร้างโปรไฟล์สำหรับการซื้อสินค้า';

  @override
  String get personalDetails => 'ข้อมูลส่วนตัว';

  @override
  String get profilePhoto => 'รูปโปรไฟล์';

  @override
  String get changeProfilePhoto => 'เปลี่ยนรูปโปรไฟล์';

  @override
  String get gallery => 'แกลเลอรี';

  @override
  String get camera => 'กล้อง';

  @override
  String get name => 'ชื่อ';

  @override
  String get lastname => 'นามสกุล';

  @override
  String get age => 'อายุ';

  @override
  String get mustBeAtLeast18 => 'ต้องมีอายุอย่างน้อย 18 ปี';

  @override
  String get gender => 'เพศ';

  @override
  String get deliveryAddress => 'ที่อยู่จัดส่ง';

  @override
  String get signInDetails => 'ข้อมูลเข้าสู่ระบบ';

  @override
  String get validEmailRequired => 'กรุณากรอกอีเมลให้ถูกต้อง';

  @override
  String get confirmPassword => 'ยืนยันรหัสผ่าน';

  @override
  String get creating => 'กำลังสร้างบัญชี...';

  @override
  String get createAccountButton => 'สร้างบัญชี';

  @override
  String get alreadyHaveAnAccountLogin => 'มีบัญชีอยู่แล้ว? เข้าสู่ระบบ';

  @override
  String get accountCreatedYouAreSignedIn => 'สร้างบัญชีแล้ว เข้าสู่ระบบเรียบร้อย';

  @override
  String get registrationFailed => 'สมัครสมาชิกไม่สำเร็จ';

  @override
  String get myCart => 'ตะกร้าของฉัน';

  @override
  String get yourCartIsEmpty => 'ตะกร้าของคุณว่าง';

  @override
  String get addProductsFromTheHomeScreen => 'เลือกสินค้าเพิ่มจากหน้าแรกเมื่อพร้อม';

  @override
  String get remove => 'ลบ';

  @override
  String get all => 'ทั้งหมด';

  @override
  String get userStatusAll => 'ผู้ใช้ทั้งหมด';

  @override
  String get userStatusActive => 'ใช้งานอยู่';

  @override
  String get userStatusBanned => 'ถูกระงับ';

  @override
  String get userStatusAdmins => 'ผู้ดูแลระบบ';

  @override
  String get total => 'รวมทั้งหมด';

  @override
  String get checkout => 'ชำระเงิน';

  @override
  String get paymentDidNotFinishButYour =>
      'การชำระเงินยังไม่เสร็จ แต่ระบบสร้างคำสั่งซื้อแล้ว เปิดคำสั่งซื้อเพื่อลองใหม่หรือตรวจสอบสถานะ';

  @override
  String get viewOrder => 'ดูคำสั่งซื้อ';

  @override
  String get paymentSubmittedOrderStatusUpdatesAfter =>
      'ส่งการชำระเงินแล้ว สถานะคำสั่งซื้อจะอัปเดตหลังการยืนยัน';

  @override
  String deliveryEstimate(String days) {
    return 'ได้รับประมาณ $days';
  }

  @override
  String namedDeliveryEstimate(String shop, String days) {
    return '$shop: ได้รับประมาณ $days';
  }

  @override
  String deliveryDayRange(String from, String until) {
    return '$from – $until';
  }

  @override
  String get deliveryTimesTitle => 'ระยะเวลาจัดส่ง';

  @override
  String get deliveryTimesHelp =>
      'ลูกค้าจะเห็นช่วงวันที่คาดว่าจะได้รับสินค้า วันเตรียมของจะข้ามวันหยุดของร้าน ส่วนวันเดินทางนับทุกวัน เว้นว่างทั้งสามช่องหากไม่ต้องการแสดงวันที่';

  @override
  String get packingDaysField => 'จำนวนวันทำการก่อนส่งมอบพัสดุ';

  @override
  String packingDaysInvalid(int days) {
    return 'กรอก 0 ถึง $days วัน';
  }

  @override
  String get deliveryMinDaysField => 'ระยะเวลาขนส่งเร็วที่สุด (วัน)';

  @override
  String get deliveryMaxDaysField => 'ระยะเวลาขนส่งนานที่สุด (วัน)';

  @override
  String deliveryDaysInvalid(int days) {
    return 'กรอก 1 ถึง $days วัน';
  }

  @override
  String get deliveryMaxBelowMin => 'ระยะเวลานานที่สุดต้องไม่น้อยกว่าเร็วที่สุด';

  @override
  String get standardDelivery => 'จัดส่งมาตรฐาน';

  @override
  String get domesticShipping => 'จัดส่งภายในประเทศ';

  @override
  String get free => 'ฟรี';

  @override
  String get payment => 'การชำระเงิน';

  @override
  String get secureCashlessPayment => 'ชำระเงินแบบไร้เงินสดอย่างปลอดภัย';

  @override
  String get nothingToCheckout => 'ไม่มีสินค้าให้ชำระเงิน';

  @override
  String get addAProductBeforePlacingAn => 'เพิ่มสินค้าก่อนทำรายการสั่งซื้อ';

  @override
  String get seller => 'ผู้ขาย';

  @override
  String get shopAndPlatformVouchers => 'โค้ดร้านค้าและแพลตฟอร์ม';

  @override
  String get shopVoucher => 'โค้ดร้านค้า';

  @override
  String get platformVoucher => 'โค้ดแพลตฟอร์ม';

  @override
  String get applyVouchers => 'ใช้โค้ด';

  @override
  String get subtotal => 'ยอดสินค้า';

  @override
  String get placeOrderPay => 'สั่งซื้อและชำระเงิน';

  @override
  String get notifications => 'การแจ้งเตือน';

  @override
  String get readAll => 'อ่านทั้งหมด';

  @override
  String get noNotifications => 'ยังไม่มีการแจ้งเตือน';

  @override
  String get paymentAndShippingUpdatesWillAppear => 'สถานะการชำระเงินและการจัดส่งจะแสดงที่นี่';

  @override
  String get refundRequests => 'คำขอคืนเงิน';

  @override
  String get noRefundRequests => 'ยังไม่มีคำขอคืนเงิน';

  @override
  String get eligibleDeliveredOrdersCanBeRequested =>
      'ขอคืนเงินสำหรับคำสั่งซื้อที่จัดส่งแล้วได้จากหน้ารายละเอียด';

  @override
  String get refundProcessing => 'กำลังดำเนินการคืนเงิน';

  @override
  String get refundCompleted => 'คืนเงินสำเร็จ';

  @override
  String get refundNeedsAttention => 'การคืนเงินต้องตรวจสอบ';

  @override
  String get requestRejected => 'คำขอถูกปฏิเสธ';

  @override
  String get underManualReview => 'กำลังตรวจสอบ';

  @override
  String get requestReceived => 'ได้รับคำขอแล้ว';

  @override
  String get thePaymentProviderIsProcessingYour =>
      'ผู้ให้บริการชำระเงินกำลังดำเนินการ หน้านี้จะอัปเดตอัตโนมัติ';

  @override
  String get theProviderConfirmedYourRefund => 'ผู้ให้บริการยืนยันการคืนเงินแล้ว';

  @override
  String get theProviderCouldNotCompleteThis =>
      'ผู้ให้บริการไม่สามารถคืนเงินได้ ฝ่ายช่วยเหลือจะตรวจสอบโดยไม่ทำรายการซ้ำ';

  @override
  String get theRequestDidNotMeetThe => 'คำขอไม่เป็นไปตามนโยบาย';

  @override
  String get weWillNotifyYouWhenThe => 'เราจะแจ้งเตือนเมื่อสถานะการตรวจสอบเปลี่ยนแปลง';

  @override
  String get customerSupport => 'ศูนย์ช่วยเหลือ';

  @override
  String get newTicket => 'สร้างคำร้อง';

  @override
  String get noSupportTickets => 'ยังไม่มีคำร้องช่วยเหลือ';

  @override
  String get createATicketWhenYouNeed =>
      'สร้างคำร้องเมื่อต้องการความช่วยเหลือเกี่ยวกับคำสั่งซื้อหรือบัญชี';

  @override
  String get wishlist => 'รายการโปรด';

  @override
  String get yourWishlistIsEmpty => 'ยังไม่มีสินค้าโปรด';

  @override
  String get saveProductsHereSoYouCan => 'บันทึกสินค้าที่สนใจเพื่อกลับมาดูได้ง่าย';

  @override
  String get profile => 'โปรไฟล์';

  @override
  String get cart => 'ตะกร้า';

  @override
  String get discoverProducts => 'เลือกซื้อสินค้า';

  @override
  String get curatedPicksFromTrustedSellers => 'สินค้าคัดสรรจากผู้ขายที่เชื่อถือได้';

  @override
  String get searchProducts => 'ค้นหาสินค้า';

  @override
  String get noProductsYet => 'ยังไม่มีสินค้า';

  @override
  String get productsWillAppearHereAfterSellers => 'สินค้าจะแสดงที่นี่เมื่อผู้ขายเพิ่มสินค้า';

  @override
  String get customer => 'ลูกค้า';

  @override
  String get home => 'หน้าแรก';

  @override
  String get following => 'ร้านค้าที่ติดตาม';

  @override
  String get myOrders => 'คำสั่งซื้อของฉัน';

  @override
  String get customerSupportMenu => 'ศูนย์ช่วยเหลือ';

  @override
  String get refundRequestsMenu => 'คำขอคืนเงิน';

  @override
  String get preferences => 'ตั้งค่า';

  @override
  String get logout => 'ออกจากระบบ';

  @override
  String get recentlyViewed => 'ดูล่าสุด';

  @override
  String get noOrdersYet => 'ยังไม่มีคำสั่งซื้อ';

  @override
  String get placedOrdersWillAppearHerePull => 'คำสั่งซื้อจะแสดงที่นี่ ลากลงเพื่อรีเฟรช';

  @override
  String get orderDetails => 'รายละเอียดคำสั่งซื้อ';

  @override
  String get thisPageRefreshesWhilePaymentConfirmation =>
      'หน้านี้จะรีเฟรชระหว่างรอยืนยันการชำระเงิน';

  @override
  String get pullDownAtAnyTimeTo => 'ลากลงเพื่ออัปเดตคำสั่งซื้อนี้ได้ตลอดเวลา';

  @override
  String get requestRefund => 'ขอคืนเงิน';

  @override
  String get refundRequestSubmitted => 'ส่งคำขอคืนเงินแล้ว';

  @override
  String get productDetail => 'รายละเอียดสินค้า';

  @override
  String get removeFromWishlist => 'ลบออกจากรายการโปรด';

  @override
  String get addToWishlist => 'เพิ่มในรายการโปรด';

  @override
  String get stock => 'คงเหลือ';

  @override
  String get chooseAnOption => 'เลือกตัวเลือกสินค้า';

  @override
  String get selectAnAvailableOptionBeforePurchasing => 'เลือกตัวเลือกที่พร้อมจำหน่ายก่อนสั่งซื้อ';

  @override
  String get description => 'รายละเอียด';

  @override
  String get noProductDescriptionHasBeenAdded => 'ยังไม่มีรายละเอียดสินค้า';

  @override
  String get addedToCart => 'เพิ่มลงตะกร้าแล้ว';

  @override
  String get chooseAnOptionToContinue => 'เลือกตัวเลือกสินค้าเพื่อดำเนินการต่อ';

  @override
  String get addToCart => 'เพิ่มลงตะกร้า';

  @override
  String get buyNow => 'ซื้อทันที';

  @override
  String get verifiedReviews => 'รีวิวจากผู้ซื้อจริง';

  @override
  String get noReviewsYet => 'ยังไม่มีรีวิว';

  @override
  String get saveProfile => 'บันทึกโปรไฟล์';

  @override
  String get notSet => 'ยังไม่ได้ตั้งค่า';

  @override
  String get editProfile => 'แก้ไขโปรไฟล์';

  @override
  String get applyAsSeller => 'สมัครเป็นผู้ขาย';

  @override
  String get sellerApplicationPending => 'ใบสมัครผู้ขายรอตรวจสอบ';

  @override
  String get pleaseCompleteNameAgeAndGender => 'กรุณากรอกชื่อ อายุ และเพศให้ครบถ้วน';

  @override
  String get shopName => 'ชื่อร้าน';

  @override
  String get shopLocation => 'ที่ตั้งร้าน';

  @override
  String get taxPayerNumber => 'เลขประจำตัวผู้เสียภาษี';

  @override
  String get yourApplicationWillBeReviewedThis =>
      'ใบสมัครของคุณจะถูกตรวจสอบเพื่อยืนยันข้อมูลผู้ขาย';

  @override
  String get submit => 'ส่งข้อมูล';

  @override
  String get applicationSubmitted => 'ส่งใบสมัครแล้ว';

  @override
  String get orderUpdated => 'อัปเดตคำสั่งซื้อแล้ว';

  @override
  String get couponUpdated => 'อัปเดตคูปองแล้ว';

  @override
  String get stockLedger => 'บัญชีสต็อก';

  @override
  String get coupons => 'คูปอง';

  @override
  String get product => 'สินค้า';

  @override
  String get createYourFirstProductToStart => 'สร้างสินค้าชิ้นแรกเพื่อเริ่มขาย';

  @override
  String get createProduct => 'สร้างสินค้า';

  @override
  String get ordersFromCustomersWillAppearHere => 'คำสั่งซื้อจากลูกค้าจะแสดงที่นี่';

  @override
  String get deleteProduct => 'ลบสินค้า?';

  @override
  String get thisProductWillBeRemovedFrom => 'สินค้านี้จะถูกลบออกจากร้านของคุณ';

  @override
  String get shopVouchers => 'คูปองร้านค้า';

  @override
  String get createSellerFundedOffersAndControl =>
      'สร้างส่วนลดที่ร้านค้าเป็นผู้สนับสนุนและควบคุมช่วงเวลาใช้งาน';

  @override
  String get create => 'สร้าง';

  @override
  String get noCouponsYet => 'ยังไม่มีคูปอง';

  @override
  String get createAShopVoucherToReward => 'สร้างคูปองร้านค้าเพื่อมอบส่วนลดให้ลูกค้า';

  @override
  String get pause => 'หยุดชั่วคราว';

  @override
  String get activate => 'เปิดใช้งาน';

  @override
  String get createShopVoucher => 'สร้างคูปองร้านค้า';

  @override
  String get couponCode => 'รหัสคูปอง';

  @override
  String get discountType => 'ประเภทส่วนลด';

  @override
  String get percent => 'เปอร์เซ็นต์';

  @override
  String get fixedAmount => 'จำนวนเงินคงที่';

  @override
  String get discountPercent => 'เปอร์เซ็นต์ส่วนลด';

  @override
  String get discountAmountThb => 'ส่วนลด (บาท)';

  @override
  String get minimumSpendThb => 'ยอดขั้นต่ำ (บาท)';

  @override
  String get usageLimit => 'จำนวนสิทธิ์';

  @override
  String get startProcessing => 'เริ่มจัดเตรียม';

  @override
  String get addTrackingShip => 'เพิ่มเลขพัสดุและจัดส่ง';

  @override
  String get markDelivered => 'ทำเครื่องหมายว่าส่งแล้ว';

  @override
  String get shippingDetails => 'ข้อมูลการจัดส่ง';

  @override
  String get carrier => 'บริษัทขนส่ง';

  @override
  String get trackingNumber => 'เลขพัสดุ';

  @override
  String get shipOrder => 'จัดส่งคำสั่งซื้อ';

  @override
  String get createProductTitle => 'สร้างสินค้า';

  @override
  String get editProduct => 'แก้ไขสินค้า';

  @override
  String get editStorefront => 'แก้ไขหน้าร้าน';

  @override
  String get productName => 'ชื่อสินค้า';

  @override
  String get enterAProductName => 'กรุณากรอกชื่อสินค้า';

  @override
  String get describeTheProductInAtLeast => 'กรุณาอธิบายสินค้าอย่างน้อย 10 ตัวอักษร';

  @override
  String get price => 'ราคา';

  @override
  String get enterAPriceGreaterThan0 => 'กรุณากรอกราคามากกว่า 0';

  @override
  String get priceCannotBeOverMax => 'ราคาต้องไม่เกิน ฿1,000,000';

  @override
  String get stockQuantity => 'จำนวนคงเหลือ';

  @override
  String get enterAvailableStock => 'กรุณากรอกจำนวนคงเหลือ';

  @override
  String get stockCannotBeOver99 => 'จำนวนคงเหลือต้องไม่เกิน 99';

  @override
  String get category => 'หมวดหมู่';

  @override
  String get productImages => 'รูปสินค้า';

  @override
  String get addAtLeastOneImage => 'เพิ่มรูปสินค้าอย่างน้อย 1 รูป';

  @override
  String get chooseAProductPhotoFromYour => 'เลือกรูปจากแกลเลอรีหรือถ่ายด้วยกล้อง';

  @override
  String get saving => 'กำลังบันทึก...';

  @override
  String get saveProduct => 'บันทึกสินค้า';

  @override
  String get addAtLeastOneProductImage => 'กรุณาเพิ่มรูปสินค้าอย่างน้อย 1 รูป';

  @override
  String get unableToSaveProductPleaseCheck => 'ไม่สามารถบันทึกสินค้าได้ กรุณาตรวจสอบข้อมูลสินค้า';

  @override
  String orderStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'pending_payment': 'รอชำระเงิน',
      'paid': 'ชำระเงินแล้ว',
      'processing': 'กำลังเตรียมสินค้า',
      'shipped': 'จัดส่งแล้ว',
      'delivered': 'จัดส่งสำเร็จ',
      'cancelled': 'ยกเลิกแล้ว',
      'refunded': 'คืนเงินแล้ว',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String paymentStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'pending': 'รอการชำระเงิน',
      'paid': 'ยืนยันการชำระเงินแล้ว',
      'failed': 'การชำระเงินไม่สำเร็จ',
      'cancelled': 'ยกเลิกการชำระเงิน',
      'refunded': 'คืนเงินแล้ว',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String genderName(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'Female': 'หญิง',
      'Male': 'ชาย',
      'Other': 'อื่น ๆ',
      'other': '$gender',
    });
    return '$_temp0';
  }

  @override
  String roleName(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'customer': 'ผู้ซื้อ',
      'seller': 'ผู้ขาย',
      'admin': 'แอดมิน',
      'other': '$role',
    });
    return '$_temp0';
  }

  @override
  String sellerStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'approved': 'อนุมัติแล้ว',
      'pending': 'รอตรวจสอบ',
      'none': 'ไม่มี',
      'other': '$status',
    });
    return '$_temp0';
  }

  @override
  String get navigateBack => 'ย้อนกลับ';

  @override
  String get loadFailedTitle => 'ไม่สามารถโหลดข้อมูลได้';

  @override
  String get tryAgain => 'ลองอีกครั้ง';

  @override
  String get errorSignInAgain => 'กรุณาเข้าสู่ระบบอีกครั้งเพื่อดำเนินการต่อ';

  @override
  String get errorConnection =>
      'กรุณาตรวจสอบว่า backend กำลังทำงานและอุปกรณ์เชื่อมต่อเครือข่ายอยู่';

  @override
  String get errorGeneric => 'เกิดข้อผิดพลาด กรุณาลองอีกครั้ง';

  @override
  String get cameraPermissionRequired => 'ต้องอนุญาตใช้กล้องเพื่อถ่ายรูป';

  @override
  String get photoPermissionRequired => 'ต้องอนุญาตเข้าถึงรูปภาพเพื่อเลือกรูป';

  @override
  String get reply => 'ตอบกลับ';

  @override
  String get createSupportTicket => 'สร้างคำขอความช่วยเหลือ';

  @override
  String get supportTopicOrder => 'คำสั่งซื้อ';

  @override
  String get supportTopicAccount => 'บัญชี';

  @override
  String get supportTopicOther => 'อื่น ๆ';

  @override
  String get send => 'ส่ง';

  @override
  String get sortMostRelevant => 'เกี่ยวข้องที่สุด';

  @override
  String get sortNewest => 'ใหม่ล่าสุด';

  @override
  String get sortTopRated => 'คะแนนสูงสุด';

  @override
  String get sortMostPopular => 'ยอดนิยม';

  @override
  String get anyPrice => 'ทุกช่วงราคา';

  @override
  String get sortLabel => 'เรียงตาม';

  @override
  String get sortPriceLowToHigh => 'ราคา: ต่ำไปสูง';

  @override
  String get sortPriceHighToLow => 'ราคา: สูงไปต่ำ';

  @override
  String get priceUnder1000 => 'ต่ำกว่า ฿1,000';

  @override
  String get priceOver5000 => 'มากกว่า ฿5,000';

  @override
  String get previousPage => 'หน้าก่อนหน้า';

  @override
  String get nextPage => 'หน้าถัดไป';

  @override
  String catalogPageSummary(int page, int totalPages, int total) {
    return 'หน้า $page จาก $totalPages • สินค้า $total รายการ';
  }

  @override
  String get submitRequest => 'ส่งคำขอ';

  @override
  String get writeAReview => 'เขียนรีวิว';

  @override
  String get viewShop => 'ดูร้านค้า';

  @override
  String get verifiedPurchase => 'ซื้อจริง';

  @override
  String get couponVisibilityEveryone => 'ทุกคน';

  @override
  String get couponVisibilityCodeOnly => 'เฉพาะผู้มีโค้ด';

  @override
  String get noPaidSalesInPeriod => 'ยังไม่มียอดขายที่ชำระแล้วในช่วงนี้';

  @override
  String get noDailySalesYet => 'ยังไม่มียอดขายรายวัน';

  @override
  String get addVariant => 'เพิ่มตัวเลือกสินค้า';

  @override
  String get saveStorefront => 'บันทึกหน้าร้าน';

  @override
  String get storefrontProfile => 'โปรไฟล์หน้าร้าน';

  @override
  String get sortBestselling => 'ขายดี';

  @override
  String get shopPolicies => 'นโยบายร้านค้า';

  @override
  String get returnsPolicy => 'การคืนสินค้า';

  @override
  String get reviewSignInToReview => 'เข้าสู่ระบบเพื่อรีวิว';

  @override
  String get reviewCheckingPurchase => 'กำลังตรวจสอบการสั่งซื้อ';

  @override
  String get reviewCheckAgain => 'ตรวจสอบอีกครั้ง';

  @override
  String get reviewDeliveredOrdersOnly => 'เฉพาะคำสั่งซื้อที่จัดส่งสำเร็จ';

  @override
  String get reviewWriteReview => 'เขียนรีวิว';

  @override
  String get reviewAccessSignedOut => 'เข้าสู่ระบบแล้วเราจะตรวจสอบว่าสินค้านี้จัดส่งถึงคุณแล้ว';

  @override
  String get reviewAccessChecking => 'กำลังตรวจสอบคำสั่งซื้อที่จัดส่งแล้วก่อนเปิดให้รีวิว';

  @override
  String get reviewAccessFailed =>
      'ตรวจสอบสิทธิ์รีวิวไม่สำเร็จ ฟอร์มจะยังล็อกไว้จนกว่าจะตรวจสอบได้';

  @override
  String get reviewAccessEligible => 'ยืนยันการซื้อที่จัดส่งแล้วของคุณเรียบร้อย';

  @override
  String get reviewAccessLocked => 'คุณจะรีวิวสินค้านี้ได้หลังคำสั่งซื้อที่มีสินค้านี้จัดส่งสำเร็จ';

  @override
  String get loadMore => 'โหลดเพิ่ม';

  @override
  String get loadMoreFailed => 'โหลดเพิ่มไม่สำเร็จ ตรวจสอบการเชื่อมต่อแล้วลองอีกครั้ง';

  @override
  String itemCount(int count) {
    return '$count รายการ';
  }

  @override
  String unitsSoldCount(int count) {
    return 'ขายแล้ว $count ชิ้น';
  }

  @override
  String orderCount(int count) {
    return '$count คำสั่งซื้อ';
  }

  @override
  String savedCount(int count) {
    return 'บันทึกแล้ว $count';
  }

  @override
  String viewCount(int count) {
    return 'เข้าชม $count ครั้ง';
  }

  @override
  String stockCount(int count) {
    return 'คงเหลือ $count';
  }

  @override
  String lineQuantity(int count) {
    return '× $count';
  }

  @override
  String get outOfStock => 'สินค้าหมด';

  @override
  String get outOfStockHint =>
      'สินค้านี้หมดชั่วคราว กลับมาดูใหม่ภายหลังหรือเลือกดูสินค้าที่คล้ายกัน';

  @override
  String get restockAlertNotifyMe => 'แจ้งเตือนเมื่อสินค้ากลับมา';

  @override
  String get restockAlertSubscribed => 'เราจะแจ้งเตือนคุณเมื่อสินค้ากลับมามีสต็อก';

  @override
  String get restockAlertCancel => 'ยกเลิก';

  @override
  String get restockAlertInStock => 'สินค้านี้กลับมามีสต็อกแล้ว สั่งซื้อได้เลย';

  @override
  String get productQuestionsTitle => 'คำถามและคำตอบ';

  @override
  String get askAQuestion => 'ถามคำถาม';

  @override
  String get noProductQuestionsYet => 'ยังไม่มีคำถาม ถามผู้ขายเกี่ยวกับสินค้านี้ได้เลย';

  @override
  String get questionAwaitingAnswer => 'รอผู้ขายตอบ';

  @override
  String get sellerAnswerLabel => 'คำตอบจากผู้ขาย';

  @override
  String questionAskedBy(String name) {
    return 'ถามโดย $name';
  }

  @override
  String get questionFieldLabel => 'คำถามของคุณ';

  @override
  String get questionFieldHint => '10 ถึง 500 ตัวอักษร';

  @override
  String get questionPosted => 'ส่งคำถามแล้ว ผู้ขายจะได้รับการแจ้งเตือน';

  @override
  String get answerQuestion => 'ตอบ';

  @override
  String get editAnswer => 'แก้ไขคำตอบ';

  @override
  String get answerFieldLabel => 'คำตอบของคุณ';

  @override
  String get answerSaved => 'บันทึกคำตอบแล้ว ผู้ถามจะได้รับการแจ้งเตือน';

  @override
  String get sellerQuestionsTab => 'คำถาม';

  @override
  String get noSellerQuestions => 'ยังไม่มีคำถามจากผู้ซื้อ';

  @override
  String get questionInvalidLength =>
      'คำถามต้องมี 10 ถึง 500 ตัวอักษร และคำตอบ 2 ถึง 1,000 ตัวอักษร';

  @override
  String get ownProductQuestion => 'คุณไม่สามารถถามเกี่ยวกับสินค้าของตัวเองได้';

  @override
  String get tooManyOpenQuestions => 'รอให้ผู้ขายตอบคำถามก่อนหน้าของคุณสำหรับสินค้านี้ก่อน';

  @override
  String get downloadReceipt => 'ดาวน์โหลดใบเสร็จ';

  @override
  String get receiptUnavailable => 'ใบเสร็จจะพร้อมให้ดาวน์โหลดเมื่อชำระเงินแล้ว';

  @override
  String get adminSupportTab => 'ช่วยเหลือ';

  @override
  String get adminRefundsTab => 'คืนเงิน';

  @override
  String get adminQuestionsTab => 'คำถาม';

  @override
  String get adminFilterAll => 'ทั้งหมด';

  @override
  String get ticketStatusOpen => 'เปิดอยู่';

  @override
  String get ticketStatusInProgress => 'กำลังดำเนินการ';

  @override
  String get ticketStatusResolved => 'แก้ไขแล้ว';

  @override
  String get ticketStatusClosed => 'ปิดแล้ว';

  @override
  String get ticketPriorityLow => 'ต่ำ';

  @override
  String get ticketPriorityNormal => 'ปกติ';

  @override
  String get ticketPriorityHigh => 'สูง';

  @override
  String get ticketPriorityUrgent => 'เร่งด่วน';

  @override
  String get ticketStatusLabel => 'สถานะ';

  @override
  String get ticketPriorityLabel => 'ความสำคัญ';

  @override
  String get supportAuthorCustomer => 'ลูกค้า';

  @override
  String get supportAuthorSupport => 'ฝ่ายช่วยเหลือ';

  @override
  String get adminReplyHint => 'ตอบกลับลูกค้า';

  @override
  String get adminReplyRequired => 'เขียนคำตอบก่อน';

  @override
  String get adminSendReply => 'ส่งคำตอบ';

  @override
  String get adminSaveTicket => 'บันทึกสถานะ';

  @override
  String get noAdminSupportTickets => 'ไม่มีคำขอความช่วยเหลือที่ตรงกัน';

  @override
  String get adminReplySent => 'ส่งคำตอบแล้ว';

  @override
  String get adminTicketSaved => 'อัปเดตคำขอแล้ว';

  @override
  String adminRefundOrder(String orderId) {
    return 'คำสั่งซื้อ $orderId';
  }

  @override
  String adminRefundRisk(int score) {
    return 'ความเสี่ยง $score';
  }

  @override
  String adminRefundProvider(String status) {
    return 'สถานะผู้ให้บริการ: $status';
  }

  @override
  String get adminRefundNoteLabel => 'หมายเหตุถึงลูกค้า';

  @override
  String get adminApproveRefund => 'อนุมัติ';

  @override
  String get adminRejectRefund => 'ปฏิเสธ';

  @override
  String get adminRecheckRefund => 'ตรวจสอบกับผู้ให้บริการ';

  @override
  String get adminRecheckNote =>
      'การตรวจสอบอ่านสถานะการคืนเงินจากผู้ให้บริการเท่านั้น ไม่คืนเงินซ้ำ';

  @override
  String get adminApproveRefundTitle => 'อนุมัติการคืนเงินนี้?';

  @override
  String adminApproveRefundMessage(String amount) {
    return 'ผู้ให้บริการชำระเงินจะคืนเงิน $amount ให้ลูกค้า';
  }

  @override
  String get adminRejectRefundTitle => 'ปฏิเสธการคืนเงินนี้?';

  @override
  String get adminRejectRefundMessage => 'ลูกค้าจะเห็นหมายเหตุของคุณ';

  @override
  String get noAdminRefunds => 'ไม่มีคำขอคืนเงินที่ตรงกัน';

  @override
  String get adminRefundApproved => 'อนุมัติการคืนเงินแล้ว ผู้ให้บริการกำลังดำเนินการ';

  @override
  String get adminRefundRejected => 'ปฏิเสธการคืนเงินแล้ว';

  @override
  String get adminRefundRecheckScheduled => 'ตั้งเวลาตรวจสอบกับผู้ให้บริการแล้ว';

  @override
  String get noAdminQuestions => 'ไม่มีคำถามที่ตรงกัน';

  @override
  String get adminRemoveQuestion => 'ลบ';

  @override
  String get adminRemoveQuestionTitle => 'ลบคำถามนี้?';

  @override
  String get adminRemoveQuestionMessage =>
      'คำถามจะหายไปจากหน้าสินค้า ผู้ถามจะได้รับแจ้งเหตุผล และการลบจะถูกบันทึกในบันทึกการตรวจสอบ';

  @override
  String get adminQuestionRemoved => 'ลบคำถามแล้ว';

  @override
  String get noAdminFlashSales => 'ไม่มีแฟลชเซลที่ตรงกัน';

  @override
  String get adminCancelFlashSaleTitle => 'ยกเลิกแฟลชเซลนี้?';

  @override
  String get adminCancelFlashSaleMessage =>
      'สินค้าจะกลับไปใช้ราคาปกติ และการยกเลิกจะถูกบันทึกในบันทึกการตรวจสอบ';

  @override
  String get adminKeepIt => 'เก็บไว้';

  @override
  String get sellerPayoutsTab => 'การจ่ายเงิน';

  @override
  String get payoutPending => 'รอระยะประกัน';

  @override
  String get payoutAvailable => 'พร้อมจ่าย';

  @override
  String get payoutPaidOut => 'จ่ายแล้ว';

  @override
  String payoutOwed(String amount) {
    return 'คุณค้างชำระ $amount: มีการคืนเงินของยอดขายที่จ่ายไปแล้ว จะหักจากการจ่ายเงินครั้งถัดไป';
  }

  @override
  String payoutTerms(String percent, int days) {
    return 'ค่าคอมมิชชัน $percent% จากราคาสินค้า · จ่ายหลังส่งถึง $days วัน';
  }

  @override
  String get payoutAccountTitle => 'บัญชีรับเงิน';

  @override
  String get payoutAccountMissing => 'เพิ่มบัญชีธนาคารที่ใช้รับเงินจากตลาด';

  @override
  String get payoutAccountAdd => 'เพิ่มบัญชี';

  @override
  String get payoutAccountChange => 'เปลี่ยน';

  @override
  String get payoutBankName => 'ธนาคาร';

  @override
  String get payoutAccountName => 'ชื่อบัญชี';

  @override
  String get payoutAccountNumber => 'เลขที่บัญชี';

  @override
  String get payoutAccountSaved => 'บันทึกบัญชีรับเงินแล้ว';

  @override
  String get payoutNameRule => 'กรอก 2–80 ตัวอักษร';

  @override
  String get payoutNumberRule => 'กรอกตัวเลข 6–20 หลัก';

  @override
  String get invalidPayoutAccount =>
      'ตรวจสอบบัญชี: ชื่อธนาคารและชื่อบัญชี 2–80 ตัวอักษร เลขที่บัญชี 6–20 หลัก';

  @override
  String get payoutLedgerTitle => 'ความเคลื่อนไหว';

  @override
  String get noPayoutActivity => 'คำสั่งซื้อที่จัดส่งสำเร็จจะแสดงที่นี่พร้อมค่าคอมมิชชัน';

  @override
  String ledgerSale(String order) {
    return 'ยอดขาย · คำสั่งซื้อ $order';
  }

  @override
  String ledgerReversal(String order) {
    return 'คืนเงิน · คำสั่งซื้อ $order';
  }

  @override
  String ledgerPayout(String reference) {
    return 'จ่ายเงิน · $reference';
  }

  @override
  String ledgerBreakdown(String items, String commission, String shipping) {
    return 'สินค้า $items · ค่าคอมมิชชัน $commission · ค่าส่ง $shipping';
  }

  @override
  String ledgerAvailableOn(String date) {
    return 'พร้อมจ่าย $date';
  }

  @override
  String get flashSaleTitle => 'แฟลชเซล';

  @override
  String flashSaleEndsIn(String time) {
    return 'สิ้นสุดใน $time';
  }

  @override
  String get flashSaleEnded => 'แฟลชเซลสิ้นสุดแล้ว';

  @override
  String flashSaleDaysClock(int days, String clock) {
    return '$days วัน $clock';
  }

  @override
  String flashSaleUnitsLeft(int count) {
    return 'เหลือ $count ชิ้นในราคานี้';
  }

  @override
  String flashSalePerCustomer(int count) {
    return 'จำกัด $count ชิ้นต่อคน';
  }

  @override
  String flashSaleRegularPrice(String price) {
    return 'ราคาปกติ $price';
  }

  @override
  String flashSaleSeeAll(String time) {
    return 'แฟลชเซลสิ้นสุดใน $time';
  }

  @override
  String get sellerFlashSalesTab => 'แฟลชเซล';

  @override
  String get noSellerFlashSales =>
      'ยังไม่มีแฟลชเซล เริ่มแฟลชเซลเพื่อลดราคาสินค้าจำนวนจำกัดในช่วงเวลาสั้น ๆ';

  @override
  String get newFlashSale => 'สร้างแฟลชเซล';

  @override
  String get flashSaleProductLabel => 'สินค้า';

  @override
  String get flashSaleDiscountLabel => 'ส่วนลด (%)';

  @override
  String get flashSaleUnitsLabel => 'จำนวนชิ้นในราคาลด';

  @override
  String get flashSalePerCustomerLabel => 'จำกัดต่อคน';

  @override
  String get flashSaleStartNow => 'เริ่มทันที';

  @override
  String get flashSaleStartLater => 'ตั้งเวลาเริ่ม';

  @override
  String flashSaleStartsAt(String time) {
    return 'เริ่ม $time';
  }

  @override
  String get flashSaleDurationLabel => 'ระยะเวลา';

  @override
  String flashSaleHours(int count) {
    return '$count ชั่วโมง';
  }

  @override
  String flashSaleDays(int count) {
    return '$count วัน';
  }

  @override
  String flashSaleNumberRange(int min, int max) {
    return 'กรอก $min–$max';
  }

  @override
  String get flashSaleNoProducts => 'เพิ่มสินค้าก่อนเริ่มแฟลชเซล';

  @override
  String get scheduleFlashSale => 'บันทึกแฟลชเซล';

  @override
  String get cancelFlashSale => 'ยกเลิกแฟลชเซล';

  @override
  String get flashSaleSaved => 'บันทึกแฟลชเซลแล้ว';

  @override
  String get flashSaleCancelledMessage => 'ยกเลิกแฟลชเซลแล้ว';

  @override
  String flashSaleSold(int sold, int total) {
    return 'ขายแล้ว $sold จาก $total';
  }

  @override
  String get flashSaleStatusScheduled => 'ตั้งเวลาไว้';

  @override
  String get flashSaleStatusActive => 'กำลังลดราคา';

  @override
  String get flashSaleStatusSoldOut => 'ขายหมดแล้ว';

  @override
  String get flashSaleStatusEnded => 'สิ้นสุดแล้ว';

  @override
  String get flashSaleStatusCancelled => 'ยกเลิกแล้ว';

  @override
  String get flashSaleLimit => 'ซื้อในราคาแฟลชเซลได้ไม่ถึงจำนวนนี้ กรุณาลดจำนวน';

  @override
  String get flashSaleOverlap => 'สินค้านี้มีแฟลชเซลในช่วงเวลานั้นอยู่แล้ว';

  @override
  String get invalidFlashSale =>
      'ตรวจสอบแฟลชเซล: ลด 5–90% นาน 15 นาทีถึง 7 วัน เริ่มภายใน 30 วัน และจำกัดไม่เกิน 10 ชิ้นต่อคน';

  @override
  String get flashSaleClosed => 'แฟลชเซลนี้สิ้นสุดหรือถูกยกเลิกแล้ว';

  @override
  String restockWaitingCount(int count) {
    return 'ลูกค้ารอ $count คน';
  }

  @override
  String get loadingContent => 'กำลังโหลด';

  @override
  String get analytics => 'วิเคราะห์';

  @override
  String get revenue30Days => 'รายได้ 30 วัน';

  @override
  String get paidOrders => 'คำสั่งซื้อที่ชำระแล้ว';

  @override
  String get unitsSold => 'จำนวนที่ขายได้';

  @override
  String get averageOrder => 'ยอดเฉลี่ยต่อคำสั่งซื้อ';

  @override
  String get lowStock => 'สินค้าใกล้หมด';

  @override
  String get topProducts => 'สินค้าขายดี';

  @override
  String get dailyPerformance => 'ผลงานรายวัน';

  @override
  String get promotionDiscount => 'ส่วนลดโปรโมชัน';

  @override
  String promotionWithCode(String code) {
    return 'โปรโมชัน ($code)';
  }

  @override
  String get pushSettingsTitle => 'ตั้งค่าการแจ้งเตือนพุช';

  @override
  String get pushSettingsSubtitle =>
      'เลือกประเภทการแจ้งเตือนที่ต้องการให้ส่งถึงอุปกรณ์นี้ กล่องข้อความในแอปจะรับทุกอัปเดตเสมอ';

  @override
  String get pushSettingsSaved => 'บันทึกการตั้งค่าการแจ้งเตือนแล้ว';

  @override
  String get pushSettingsLoadFailed => 'โหลดการตั้งค่าการแจ้งเตือนไม่สำเร็จ';

  @override
  String get pushCategoryOrdersTitle => 'คำสั่งซื้อ การคืนเงิน และฝ่ายบริการลูกค้า';

  @override
  String get pushCategoryOrdersBody =>
      'ยืนยันการชำระเงิน อัปเดตการจัดส่ง ผลการคืนเงิน และข้อความจากฝ่ายบริการลูกค้า';

  @override
  String get pushCategoryStockAlertsTitle => 'แจ้งเตือนสต็อกสินค้า';

  @override
  String get pushCategoryStockAlertsBody =>
      'เมื่อสินค้าที่หมดสต็อกที่คุณกดแจ้งเตือนกลับมามีสินค้าอีกครั้ง และสำหรับผู้ขายเมื่อสินค้าใกล้หมด';

  @override
  String get pushCategoryQuestionsTitle => 'คำถามและแชท';

  @override
  String get pushCategoryQuestionsBody =>
      'คำตอบสำหรับคำถามของคุณ คำถามใหม่จากลูกค้าสำหรับผู้ขาย และข้อความแชท';

  @override
  String get pushCategoryShopsTitle => 'ร้านค้าที่ติดตาม';

  @override
  String get pushCategoryShopsBody => 'สินค้าใหม่ คูปอง และรางวัลจากร้านค้าที่คุณติดตาม';

  @override
  String get pushOpenAction => 'เปิดดู';

  @override
  String get reviewRatingLabel => 'คะแนน';

  @override
  String reviewStars(int count) {
    return '$count ดาว';
  }

  @override
  String get reviewTitleLabel => 'หัวข้อ';

  @override
  String get reviewBodyLabel => 'รีวิว';

  @override
  String get reviewTitleRule => 'ใช้อย่างน้อย 3 ตัวอักษร';

  @override
  String get reviewBodyRule => 'ใช้อย่างน้อย 10 ตัวอักษร';

  @override
  String get reviewAddPhoto => 'เพิ่มรูป';

  @override
  String reviewPhotosHint(int max) {
    return 'เพิ่มรูปสินค้าที่ได้รับได้สูงสุด $max รูป';
  }

  @override
  String get reviewRemovePhoto => 'ลบรูป';

  @override
  String get reviewPhotoUploading => 'กำลังอัปโหลดรูป…';

  @override
  String reviewPhotoLabel(int index, int count) {
    return 'รูปที่ $index จาก $count';
  }

  @override
  String get invalidReviewPhoto => 'แนบรูปเหล่านี้ไม่ได้ กรุณาลบแล้วอัปโหลดใหม่';

  @override
  String get pushCategoryWishlistDealsTitle => 'ดีลสินค้าในรายการโปรด';

  @override
  String get pushCategoryWishlistDealsBody =>
      'ราคาลดตั้งแต่ 5% ขึ้นไป และแฟลชเซลของสินค้าในรายการโปรดของคุณ';

  @override
  String get reportContent => 'รายงาน';

  @override
  String get reportReviewTitle => 'รายงานรีวิวนี้';

  @override
  String get reportQuestionTitle => 'รายงานคำถามนี้';

  @override
  String get reportIntro =>
      'บอกเราว่ามีปัญหาอะไร ทีมงานจะตรวจสอบทุกรายงาน เนื้อหาจะยังแสดงอยู่จนกว่าทีมงานจะตัดสิน';

  @override
  String get reportReasonSpam => 'สแปมหรือโฆษณา';

  @override
  String get reportReasonOffensive => 'ไม่สุภาพหรือก้าวร้าว';

  @override
  String get reportReasonOffTopic => 'ไม่เกี่ยวกับสินค้านี้';

  @override
  String get reportReasonPersonalInfo => 'ข้อมูลส่วนตัว';

  @override
  String get reportReasonOther => 'อื่น ๆ';

  @override
  String get reportNoteLabel => 'รายละเอียด (ไม่บังคับ)';

  @override
  String get reportNoteRequired => 'อธิบายปัญหาอย่างน้อย 10 ตัวอักษร';

  @override
  String get reportSubmit => 'ส่งรายงาน';

  @override
  String get reportSent => 'ขอบคุณ ทีมงานจะตรวจสอบรายงานนี้';

  @override
  String get reportOwnContent => 'คุณรายงานรีวิวหรือคำถามของตัวเองไม่ได้';

  @override
  String get reportAlreadySent => 'คุณรายงานรายการนี้ไปแล้ว';

  @override
  String get reportInvalid => 'เลือกเหตุผล และเขียนรายละเอียดไม่เกิน 500 ตัวอักษร';

  @override
  String get adminReportsTab => 'รายงาน';

  @override
  String get adminReportStatusOpen => 'รอตรวจสอบ';

  @override
  String get adminReportStatusDismissed => 'ปิดรายงานแล้ว';

  @override
  String get adminReportStatusActioned => 'ลบแล้ว';

  @override
  String get noAdminReports => 'ไม่มีรายงานในหมวดนี้';

  @override
  String get adminReportedReview => 'รีวิว';

  @override
  String get adminReportedQuestion => 'คำถาม';

  @override
  String adminReportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count รายงาน');
    return '$_temp0';
  }

  @override
  String get adminReportContentMissing => 'ถูกลบไปแล้ว';

  @override
  String get adminDismissReports => 'ปิดรายงาน';

  @override
  String get adminReportsDismissed => 'ปิดรายงานแล้ว เนื้อหายังแสดงอยู่';

  @override
  String get adminRemoveReviewTitle => 'ลบรีวิวนี้หรือไม่';

  @override
  String get adminRemoveReviewMessage =>
      'รีวิวจะหายจากหน้าสินค้าและคะแนนจะคำนวณใหม่ ผู้เขียนจะได้รับแจ้งเหตุผล และการลบจะถูกบันทึกไว้';

  @override
  String get adminRemoveReasonLabel => 'เหตุผลที่แจ้งผู้เขียน';

  @override
  String get adminRemovePhoto => 'ลบรูป';

  @override
  String get adminRemovePhotoTitle => 'ลบรูปนี้หรือไม่';

  @override
  String get adminRemovePhotoMessage =>
      'รีวิวยังอยู่แต่ไม่มีรูปนี้ ผู้เขียนจะได้รับแจ้งเหตุผล และการลบจะถูกบันทึกไว้';

  @override
  String get adminReviewRemoved => 'ลบรีวิวแล้ว';

  @override
  String get adminReviewPhotoRemoved => 'ลบรูปแล้ว';

  @override
  String get contentRemovedReviewTitle => 'รีวิวของคุณถูกลบ';

  @override
  String get contentRemovedPhotoTitle => 'รูปในรีวิวของคุณถูกลบ';

  @override
  String get contentRemovedQuestionTitle => 'คำถามของคุณถูกลบ';

  @override
  String contentRemovedBody(String reason) {
    return 'เหตุผล: $reason แตะเพื่อเปิดหน้าสินค้า';
  }

  @override
  String adminReviewBy(String name) {
    return 'โดย $name';
  }

  @override
  String get navHomeTab => 'หน้าแรก';

  @override
  String get navWishlistTab => 'ถูกใจ';

  @override
  String get navCartTab => 'ตะกร้า';

  @override
  String get navNotificationsTab => 'แจ้งเตือน';

  @override
  String get navAccountTab => 'บัญชี';

  @override
  String navUnreadNotifications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ยังไม่ได้อ่าน $count รายการแจ้งเตือน',
    );
    return '$_temp0';
  }

  @override
  String get accountShoppingSection => 'การสั่งซื้อ';

  @override
  String get followingEmptyTitle => 'ยังไม่ได้ติดตามร้านค้า';

  @override
  String get followingEmptyMessage => 'ติดตามร้านค้าเพื่อดูสินค้าและโค้ดส่วนลดของร้านได้ที่นี่';

  @override
  String followingFollowerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'ผู้ติดตาม $count คน');
    return '$_temp0';
  }

  @override
  String followingAlertsOn(String shop) {
    return 'ปิดการแจ้งเตือนจาก $shop';
  }

  @override
  String followingAlertsOff(String shop) {
    return 'เปิดการแจ้งเตือนจาก $shop';
  }

  @override
  String shopLogoLabel(String shop) {
    return 'โลโก้ร้าน $shop';
  }

  @override
  String get chatsTitle => 'แชท';

  @override
  String get shopChatsTitle => 'แชทของร้าน';

  @override
  String get orderChangeAddress => 'เปลี่ยนที่อยู่';

  @override
  String get orderAddressChanged => 'คำสั่งซื้อจะจัดส่งไปยังที่อยู่ใหม่';

  @override
  String get orderAddressChangeClosed =>
      'ร้านค้ากำลังเตรียมคำสั่งซื้อนี้แล้ว จึงเปลี่ยนที่อยู่ไม่ได้';

  @override
  String get addressChangedNoticeTitle => 'เปลี่ยนที่อยู่จัดส่งแล้ว';

  @override
  String addressChangedNoticeBody(String order) {
    return 'ลูกค้าเปลี่ยนที่อยู่ของคำสั่งซื้อ #$order กรุณาตรวจสอบก่อนแพ็กสินค้า';
  }

  @override
  String get compareAdd => 'เปรียบเทียบ';

  @override
  String compareOpen(int count) {
    return 'เปรียบเทียบ $count สินค้า';
  }

  @override
  String compareFull(int max) {
    return 'เปรียบเทียบได้ครั้งละ $max สินค้า กรุณานำออกก่อนหนึ่งรายการ';
  }

  @override
  String get compareTitle => 'เปรียบเทียบสินค้า';

  @override
  String get compareClear => 'นำสินค้าออกทั้งหมด';

  @override
  String compareRemove(String product) {
    return 'นำ $product ออกจากการเปรียบเทียบ';
  }

  @override
  String get compareEmptyTitle => 'ยังไม่มีสินค้าให้เปรียบเทียบ';

  @override
  String get compareEmptyBody => 'เปิดหน้าสินค้าแล้วแตะ เปรียบเทียบ เพื่อเพิ่มที่นี่';

  @override
  String get compareNotLoaded => 'โหลดไม่สำเร็จ';

  @override
  String get compareRating => 'คะแนน';

  @override
  String get compareNoRating => 'ยังไม่มีคะแนน';

  @override
  String get compareStock => 'สินค้าคงเหลือ';

  @override
  String get compareOptions => 'ตัวเลือก';

  @override
  String get compareShop => 'ร้านค้า';

  @override
  String get shipOrdersTitle => 'จัดส่งหลายคำสั่งซื้อ';

  @override
  String get shipOrdersHelp =>
      'ดาวน์โหลดคำสั่งซื้อที่รอจัดส่ง กรอกคอลัมน์ carrier และ tracking_number บันทึกเป็น CSV แล้วเลือกไฟล์ บรรทัดที่เว้นว่างจะไม่เปลี่ยนแปลง ให้เก็บเลขพัสดุเป็นข้อความ มิฉะนั้นโปรแกรมตารางจะปัดเลขยาว';

  @override
  String get shipOrdersDownload => 'ดาวน์โหลดคำสั่งซื้อที่รอส่ง';

  @override
  String get shipOrdersTypeHelp =>
      'หรือกรอกที่นี่: บริษัทขนส่งหนึ่งแห่ง และเลขพัสดุของแต่ละคำสั่งซื้อที่จะส่งตอนนี้';

  @override
  String shipOrdersCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ตรวจสอบ $count พัสดุ',
      zero: 'กรอกบริษัทขนส่งและเลขพัสดุ',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'จัดส่ง $count คำสั่งซื้อ',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'พร้อมส่ง $count คำสั่งซื้อ ยังไม่ได้จัดส่ง',
      zero: 'ไม่มีคำสั่งซื้อที่จัดส่งได้',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'จัดส่งแล้ว $count คำสั่งซื้อ',
      zero: 'ไม่มีคำสั่งซื้อที่จัดส่ง',
    );
    return '$_temp0';
  }

  @override
  String shipOrdersRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'มี $count คำสั่งซื้อที่มีปัญหาและจะไม่เปลี่ยนแปลง',
    );
    return '$_temp0';
  }

  @override
  String get shipOrdersBack => 'กลับไปที่รายการ';

  @override
  String get shipOrdersNoneTitle => 'ไม่มีคำสั่งซื้อที่ต้องส่ง';

  @override
  String get shipOrdersNoneBody => 'คำสั่งซื้อที่ชำระเงินแล้วและรอจัดส่งจะแสดงที่นี่';

  @override
  String get shipOrdersUnknown => 'ร้านของคุณไม่มีคำสั่งซื้อหมายเลขนี้';

  @override
  String get shipOrdersNotWaiting =>
      'คำสั่งซื้อนี้ไม่ได้รอจัดส่ง: ยังไม่ชำระเงิน ปิดแล้ว หรือจัดส่งแล้ว';

  @override
  String get shipOrdersDuplicate => 'คำสั่งซื้อนี้อยู่ในรายการสองครั้ง';

  @override
  String get shipOrdersRounded => 'โปรแกรมตารางปัดเลขนี้ ให้ตั้งคอลัมน์เป็นข้อความแล้วกรอกใหม่';

  @override
  String shipOrdersRequired(String column) {
    return 'ยังไม่มี$column';
  }

  @override
  String shipOrdersTooLong(String column) {
    return '$columnยาวเกิน 100 ตัวอักษร';
  }

  @override
  String quantityDiscountOffer(int count, int percent, String price) {
    return 'ซื้อตัวเลือกเดียวกัน $count ชิ้นขึ้นไป ลด $percent% เหลือชิ้นละ $price';
  }

  @override
  String quantityDiscountApplied(int percent) {
    return 'ส่วนลดซื้อหลายชิ้น $percent%';
  }

  @override
  String get quantityDiscountAdd => 'เพิ่มส่วนลดซื้อหลายชิ้น';

  @override
  String quantityDiscountAt(int count, int percent) {
    return 'ซื้อ $count ชิ้น ลด $percent%';
  }

  @override
  String get quantityDiscountTitle => 'ส่วนลดซื้อหลายชิ้น';

  @override
  String quantityDiscountHelp(String product) {
    return 'ลูกค้าที่ซื้อ $product ครบจำนวนจะได้ราคาต่อชิ้นที่ถูกลง นับแยกแต่ละตัวเลือก และแฟลชเซลจะใช้แทนส่วนลดนี้ระหว่างที่จัดอยู่';
  }

  @override
  String get quantityDiscountUnits => 'ตั้งแต่กี่ชิ้น';

  @override
  String get quantityDiscountUnitsInvalid => 'กรอก 2 ถึง 100';

  @override
  String get quantityDiscountPercent => 'ลดกี่เปอร์เซ็นต์';

  @override
  String get quantityDiscountPercentInvalid => 'กรอก 1 ถึง 90';

  @override
  String get quantityDiscountOff => 'นำออก';

  @override
  String get quantityDiscountSaved => 'อัปเดตส่วนลดซื้อหลายชิ้นแล้ว';

  @override
  String get shopNewsTitle => 'ข่าวสารจากร้าน';

  @override
  String get shopNewsHint => 'บอกสิ่งใหม่ ๆ ให้ผู้ติดตามร้าน';

  @override
  String get shopNewsIntro =>
      'ผู้ติดตามจะได้รับการแจ้งเตือน และข้อความจะแสดงในหน้าร้าน ส่งได้ 2 ข้อความใน 7 วัน';

  @override
  String get shopNewsText => 'ข้อความ';

  @override
  String get shopNewsInvalid => 'เขียน 5 ถึง 300 ตัวอักษร';

  @override
  String get shopNewsLimitError => 'คุณส่งครบ 2 ข้อความใน 7 วันที่ผ่านมาแล้ว';

  @override
  String get shopNewsProduct => 'สินค้า (ไม่บังคับ)';

  @override
  String get shopNewsNoProduct => 'ไม่มีสินค้า';

  @override
  String get shopNewsSend => 'ส่งให้ผู้ติดตาม';

  @override
  String get shopNewsSent => 'ส่งแล้ว ผู้ติดตามจะได้รับในไม่ช้า';

  @override
  String get shopNewsRemoveTitle => 'ลบข้อความนี้ไหม';

  @override
  String get shopNewsRemoveBody =>
      'ข้อความจะหายจากหน้าร้านและการแจ้งเตือนของผู้ติดตาม แต่ยังนับรวมใน 2 ข้อความต่อ 7 วัน';

  @override
  String get shopNewsRemoved => 'ลบข้อความแล้ว';

  @override
  String get shopNewsSection => 'ข่าวสาร';

  @override
  String get shopNewsSwitchTitle => 'ข่าวสารจากร้านค้า';

  @override
  String get shopNewsSwitchBody => 'ข้อความจากร้านที่คุณติดตาม ไม่เกินร้านละสองข้อความต่อสัปดาห์';

  @override
  String get reportShopNewsTitle => 'รายงานข้อความนี้';

  @override
  String get contentRemovedNewsTitle => 'ข้อความถึงผู้ติดตามของคุณถูกลบ';

  @override
  String get adminReportedShopNews => 'ข่าวสารจากร้าน';

  @override
  String get adminRemoveShopNewsTitle => 'ลบข้อความของร้านนี้ไหม';

  @override
  String get adminRemoveShopNewsMessage =>
      'ข้อความจะหายจากหน้าร้านและการแจ้งเตือนของผู้ติดตาม ร้านจะได้รับแจ้งเหตุผล และการลบถูกบันทึกในบันทึกการตรวจสอบ';

  @override
  String get adminShopNewsRemoved => 'ลบข้อความของร้านแล้ว';

  @override
  String shopNewsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ส่งได้อีก $count ข้อความใน 7 วันนี้',
      zero: 'ส่งครบแล้วใน 7 วันนี้',
    );
    return '$_temp0';
  }

  @override
  String shopNewsNoticeTitle(String shop) {
    return 'ข่าวสารจาก $shop';
  }

  @override
  String get chatWithShop => 'แชทกับร้านค้า';

  @override
  String chatMessageShop(String shop) {
    return 'ส่งข้อความถึง $shop';
  }

  @override
  String get chatMessageLabel => 'ข้อความ';

  @override
  String get chatMessageHint => 'สอบถามสต็อก ขนาด หรือการจัดส่ง';

  @override
  String get chatSend => 'ส่ง';

  @override
  String get chatsEmptyTitle => 'ยังไม่มีแชท';

  @override
  String get chatsEmptyBody => 'ส่งข้อความถึงร้านค้าได้จากหน้าสินค้า';

  @override
  String get shopChatsEmptyBody => 'ข้อความจากลูกค้าจะแสดงที่นี่';

  @override
  String get chatLoadEarlier => 'โหลดข้อความก่อนหน้า';

  @override
  String get chatAboutProduct => 'เกี่ยวกับสินค้า';

  @override
  String get chatThreadEmpty => 'ทักทายเพื่อเริ่มบทสนทนา';

  @override
  String chatNotificationTitle(String name) {
    return 'ข้อความใหม่จาก $name';
  }

  @override
  String chatUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ยังไม่ได้อ่าน $count ข้อความ',
    );
    return '$_temp0';
  }

  @override
  String chatYouPrefix(String message) {
    return 'คุณ: $message';
  }

  @override
  String get chatMenu => 'ตัวเลือกแชท';

  @override
  String get chatBlock => 'บล็อกแชท';

  @override
  String get chatUnblock => 'เลิกบล็อก';

  @override
  String get chatBlockConfirmTitle => 'บล็อกแชทนี้ไหม';

  @override
  String get chatBlockConfirmBody =>
      'ทั้งสองฝ่ายจะส่งข้อความไม่ได้จนกว่าคุณจะเลิกบล็อก ข้อความเดิมยังอยู่';

  @override
  String get chatBlockedByYou => 'คุณบล็อกแชทนี้แล้ว เลิกบล็อกเพื่อส่งข้อความ';

  @override
  String get chatBlockedByOther => 'แชทนี้ถูกบล็อก คุณส่งข้อความในแชทนี้ไม่ได้';

  @override
  String get chatMessageRemoved => 'ข้อความนี้ถูกทีมงานลบแล้ว';

  @override
  String get chatReportMessage => 'รายงานข้อความ';

  @override
  String get reportChatMessageTitle => 'รายงานข้อความนี้';

  @override
  String get contentRemovedChatTitle => 'ข้อความแชทของคุณถูกลบ';

  @override
  String get adminReportedChatMessage => 'ข้อความแชท';

  @override
  String get adminReportPrivateChat => 'แชทส่วนตัว';

  @override
  String get adminRemoveChatMessageTitle => 'ลบข้อความแชทนี้ไหม';

  @override
  String get adminRemoveChatMessageMessage =>
      'ข้อความจะแสดงว่าถูกลบในแชทส่วนตัว ผู้เขียนจะได้รับแจ้งเหตุผล และการลบถูกบันทึกในบันทึกการตรวจสอบ';

  @override
  String get adminChatMessageRemoved => 'ลบข้อความแชทแล้ว';

  @override
  String contentRemovedChatBody(String reason) {
    return 'เหตุผล: $reason แตะเพื่อเปิดแชท';
  }

  @override
  String cartSelectShop(String shop) {
    return 'เลือกสินค้าทั้งหมดจาก $shop';
  }

  @override
  String cartSelectItem(String name) {
    return 'เลือก $name เพื่อชำระเงิน';
  }

  @override
  String get cartSelectAll => 'เลือกสินค้าทั้งหมดเพื่อชำระเงิน';

  @override
  String searchShowingResultsFor(String query) {
    return 'ไม่พบผลลัพธ์ตามที่พิมพ์ แสดงผลลัพธ์สำหรับ \"$query\"';
  }

  @override
  String get searchNoResultsTitle => 'ไม่พบสินค้าที่ตรงกัน';

  @override
  String searchNoResultsBody(String query) {
    return 'ไม่มีสินค้าที่ตรงกับ \"$query\" ลองใช้คำอื่นหรือคำที่น้อยลง';
  }

  @override
  String get returnsTitle => 'การคืนสินค้า';

  @override
  String get shopReturnsTitle => 'การคืนสินค้าของร้าน';

  @override
  String get returnOrExchange => 'คืนหรือเปลี่ยนสินค้า';

  @override
  String get returnRequestTitle => 'คืนหรือเปลี่ยนสินค้าในคำสั่งซื้อนี้';

  @override
  String get returnWholeOrderHint =>
      'เลือกสินค้าที่จะคืน ตอนแรกเลือกไว้ทั้งหมด ร้านจะตรวจสอบคำขอก่อน';

  @override
  String get returnKindRefund => 'ขอคืนเงิน';

  @override
  String get returnKindExchange => 'เปลี่ยนสินค้า';

  @override
  String get returnReasonLabel => 'เหตุผล';

  @override
  String get returnReasonDamaged => 'สินค้าเสียหาย';

  @override
  String get returnReasonWrongItem => 'ได้รับสินค้าผิด';

  @override
  String get returnReasonNotAsDescribed => 'ไม่ตรงตามคำอธิบาย';

  @override
  String get returnReasonChangedMind => 'เปลี่ยนใจ';

  @override
  String get returnReasonOther => 'อื่น ๆ';

  @override
  String get returnNoteLabel => 'รายละเอียด (ไม่บังคับ)';

  @override
  String get returnNoteRequired => 'อธิบายปัญหาอย่างน้อย 10 ตัวอักษร';

  @override
  String get returnSubmit => 'ส่งคำขอ';

  @override
  String get returnStatusRequested => 'รอร้านตรวจสอบ';

  @override
  String get returnStatusApproved => 'อนุมัติแล้ว: ส่งสินค้าคืน';

  @override
  String get returnStatusRejected => 'ถูกปฏิเสธ';

  @override
  String get returnStatusCancelled => 'ยกเลิกแล้ว';

  @override
  String get returnStatusShippedBack => 'กำลังส่งคืน';

  @override
  String get returnStatusReceived => 'ร้านได้รับสินค้าแล้ว';

  @override
  String get returnStatusRefundRequested => 'กำลังตรวจสอบการคืนเงิน';

  @override
  String get returnStatusReplacementShipped => 'ส่งสินค้าทดแทนแล้ว';

  @override
  String get returnAddPhoto => 'เพิ่มรูป';

  @override
  String get returnCancel => 'ยกเลิกคำขอ';

  @override
  String get returnAddTracking => 'เพิ่มเลขพัสดุส่งคืน';

  @override
  String get returnCarrierLabel => 'ขนส่ง';

  @override
  String get returnTrackingLabel => 'เลขพัสดุ';

  @override
  String get returnTrackingRequired => 'กรอกขนส่งและเลขพัสดุ';

  @override
  String get returnApprove => 'อนุมัติ';

  @override
  String get returnReject => 'ปฏิเสธ';

  @override
  String get returnApproveNoteLabel => 'วิธีส่งคืน (ที่อยู่ หมายเหตุ)';

  @override
  String get returnRejectNoteLabel => 'เหตุผลที่ปฏิเสธ (ลูกค้าจะเห็น)';

  @override
  String get returnRejectNoteRequired => 'ระบุเหตุผลอย่างน้อย 10 ตัวอักษร';

  @override
  String get returnMarkReceived => 'ได้รับสินค้าคืนแล้ว';

  @override
  String get returnShipReplacement => 'เพิ่มเลขพัสดุสินค้าทดแทน';

  @override
  String get returnRestock => 'นำกลับเข้าสต็อก';

  @override
  String get returnChooseItems => 'เลือกสินค้าที่จะคืนอย่างน้อยหนึ่งรายการ';

  @override
  String get returnFewer => 'ลดหนึ่งชิ้น';

  @override
  String get returnMore => 'เพิ่มหนึ่งชิ้น';

  @override
  String returnUnitsOf(int count, int total) {
    return '$count จาก $total';
  }

  @override
  String returnPartOfOrder(String items) {
    return 'บางส่วนของคำสั่งซื้อ: $items';
  }

  @override
  String returnRefundAmount(String amount) {
    return 'คืนเงิน $amount';
  }

  @override
  String orderPartlyRefunded(String amount) {
    return 'คืนเงินบางส่วนแล้ว: $amount';
  }

  @override
  String get sellerInfoUnavailable => 'ไม่มีข้อมูลผู้ขาย';

  @override
  String get productVariantsTitle => 'ตัวเลือกสินค้า';

  @override
  String get returnRestockTitle => 'นำสินค้ากลับเข้าสต็อกไหม';

  @override
  String get returnRestockMessage =>
      'สินค้าทุกชิ้นในคำสั่งซื้อนี้จะกลับเข้าสต็อกและบันทึกในสมุดสต็อก ยกเลิกภายหลังไม่ได้';

  @override
  String get returnRestockedNote => 'นำกลับเข้าสต็อกแล้ว';

  @override
  String get returnsEmptyTitle => 'ยังไม่มีการคืนสินค้า';

  @override
  String get returnsEmptyBody =>
      'คืนหรือเปลี่ยนสินค้าที่ได้รับแล้วได้ภายใน 14 วันจากหน้าคำสั่งซื้อ';

  @override
  String get shopReturnsEmptyBody => 'คำขอคืนสินค้าจากลูกค้าจะแสดงที่นี่';

  @override
  String get returnShowWaiting => 'รอดำเนินการ';

  @override
  String get returnShowAll => 'ทั้งหมด';

  @override
  String get returnRequestedMessage => 'ส่งคำขอคืนสินค้าแล้ว เพิ่มรูปปัญหาได้จนกว่าร้านจะตัดสินใจ';

  @override
  String get returnUpdatedMessage => 'อัปเดตการคืนสินค้าแล้ว';

  @override
  String get returnNoticeRequested => 'มีคำขอคืนสินค้าใหม่';

  @override
  String get returnNoticeApproved => 'คำขอคืนสินค้าได้รับการอนุมัติ';

  @override
  String get returnNoticeRejected => 'คำขอคืนสินค้าถูกปฏิเสธ';

  @override
  String get returnNoticeShippedBack => 'มีสินค้ากำลังส่งคืน';

  @override
  String get returnNoticeReceived => 'ร้านได้รับสินค้าคืนแล้ว';

  @override
  String get returnNoticeReplacementShipped => 'สินค้าทดแทนกำลังจัดส่ง';

  @override
  String returnShopNote(String note) {
    return 'ร้าน: $note';
  }

  @override
  String returnFromCustomer(String name) {
    return 'จาก $name';
  }

  @override
  String returnOrderShort(String id) {
    return 'คำสั่งซื้อ #$id';
  }

  @override
  String get returnSaveParcel => 'บันทึก';

  @override
  String get passwordShow => 'แสดงรหัสผ่าน';

  @override
  String get passwordHide => 'ซ่อนรหัสผ่าน';

  @override
  String get mallBadge => 'มอลล์';

  @override
  String get checkoutVariantUnavailable => 'ตัวเลือกสินค้าที่เลือกไม่มีจำหน่ายแล้ว';

  @override
  String get shopCouponCodeHint => 'เช่น SHOP10';

  @override
  String get platformCouponCodeHint => 'เช่น SAVE10';

  @override
  String checkoutVoucherSaving(String code, String amount) {
    return '$code • ลด ฿$amount';
  }

  @override
  String get checkoutRemoveVouchers => 'ลบโค้ดส่วนลด';

  @override
  String refundOrderTitle(String id) {
    return 'คำสั่งซื้อ $id';
  }

  @override
  String get supportSubjectLabel => 'หัวข้อ';

  @override
  String get supportCategoryLabel => 'หมวดหมู่';

  @override
  String supportReplyTitle(String subject) {
    return 'ตอบกลับ: $subject';
  }

  @override
  String get refundReviewNote => 'คำขอคืนเงินจะได้รับการตรวจสอบก่อนส่งให้ผู้ให้บริการชำระเงิน';

  @override
  String get shareProduct => 'แชร์สินค้า';

  @override
  String get sellerSummaryError => 'เปิดหน้าร้านโดยตรง หรือลองโหลดข้อมูลร้านอีกครั้ง';

  @override
  String get sellerProfileLoading => 'กำลังโหลดข้อมูลร้านค้า...';

  @override
  String get shopInitialFallback => 'ร';

  @override
  String shopBannerLabel(String shop) {
    return 'แบนเนอร์ $shop';
  }

  @override
  String shopFollowersProducts(String followers, String products) {
    return 'ผู้ติดตาม $followers  •  สินค้า $products';
  }

  @override
  String followerRewardCode(String code) {
    return 'รางวัลผู้ติดตาม: $code';
  }

  @override
  String get followShop => 'ติดตาม';

  @override
  String get followingShop => 'กำลังติดตาม';

  @override
  String get languageEnglishNative => 'English';

  @override
  String get languageThaiNative => 'ไทย';

  @override
  String get sellerVoucherAudience => 'กลุ่มผู้ใช้โค้ด';

  @override
  String get sellerFirstFollowerReward => 'รางวัลสำหรับผู้ติดตามใหม่';

  @override
  String get variantsHelp => 'กำหนด SKU ขนาด/สี ราคา และสต็อกแยกกัน';

  @override
  String variantNumber(int number) {
    return 'ตัวเลือก $number';
  }

  @override
  String get removeVariant => 'ลบตัวเลือก';

  @override
  String get skuLabel => 'SKU';

  @override
  String get optionNameLabel => 'ชื่อตัวเลือก';

  @override
  String get sizeOptionalLabel => 'ขนาด (ไม่บังคับ)';

  @override
  String get colorOptionalLabel => 'สี (ไม่บังคับ)';

  @override
  String get shopProfileIntro => 'ดูแลข้อมูลร้านที่ลูกค้าใช้ตัดสินใจให้ถูกต้องและเข้าใจง่าย';

  @override
  String get shopDescriptionLabel => 'คำอธิบายร้าน';

  @override
  String get shopLocationLabel => 'ที่ตั้งร้าน';

  @override
  String get logoUrlLabel => 'URL โลโก้ (HTTPS)';

  @override
  String get bannerUrlLabel => 'URL แบนเนอร์ (HTTPS)';

  @override
  String get shippingPolicyLabel => 'นโยบายการจัดส่ง';

  @override
  String get returnPolicyLabel => 'นโยบายการคืนสินค้า';

  @override
  String get shareSeller => 'แชร์ร้านค้า';

  @override
  String get shopBestsellers => 'สินค้าขายดี';

  @override
  String get shopNewArrivals => 'สินค้ามาใหม่';

  @override
  String get shopNoMatchTitle => 'ไม่พบสินค้าที่ตรงกัน';

  @override
  String get shopNoMatchMessage => 'ลองค้นหา เลือกหมวดหมู่ หรือเรียงลำดับแบบอื่น';

  @override
  String get shopAllProducts => 'สินค้าทั้งหมด';

  @override
  String shopItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count รายการ');
    return '$_temp0';
  }

  @override
  String get shopSearchHint => 'ค้นหาในร้านนี้';

  @override
  String get shopAlertsDisable => 'ปิดการแจ้งเตือนจากร้าน';

  @override
  String get shopAlertsEnable => 'เปิดการแจ้งเตือนจากร้าน';

  @override
  String get shopStatRating => 'คะแนน';

  @override
  String get shopStatSold => 'ขายแล้ว';

  @override
  String get shopStatResponse => 'การตอบกลับ';

  @override
  String get shopStatOnTimeShip => 'ส่งตรงเวลา';

  @override
  String get shopStatAvgShip => 'ส่งเฉลี่ย';

  @override
  String get shopStatFollowers => 'ผู้ติดตาม';

  @override
  String pageOfTotal(int page, int total) {
    return 'หน้า $page จาก $total';
  }

  @override
  String get noAdminReturns => 'ไม่มีรายการคืนสินค้า';

  @override
  String get adminReturnsOpen => 'ยังไม่ปิด';

  @override
  String get adminReturnsClosed => 'ปิดแล้ว';

  @override
  String adminReturnParties(String customer, String shop) {
    return '$customer → $shop';
  }

  @override
  String get unitsReturned => 'ชิ้นที่ถูกคืน';

  @override
  String get returnsByProduct => 'การคืนสินค้าแยกตามสินค้า';

  @override
  String returnedOfSold(int returned, int sold, String rate) {
    return 'คืน $returned จาก $sold ชิ้น · $rate';
  }

  @override
  String returnedUnits(int count) {
    return 'คืน $count ชิ้น';
  }

  @override
  String returnReasonUnits(String reason, int units) {
    return '$reason: $units';
  }

  @override
  String get noReturnsInPeriod => 'ไม่มีการคืนสินค้าจากคำสั่งซื้อในช่วงนี้';

  @override
  String get signOutSessionExpired => 'เซสชันหมดอายุแล้ว กรุณาเข้าสู่ระบบอีกครั้ง';

  @override
  String get signOutSessionNotRestored => 'กู้คืนเซสชันไม่ได้ กรุณาเข้าสู่ระบบอีกครั้ง';

  @override
  String get productImportTitle => 'เพิ่มสินค้าจากไฟล์';

  @override
  String get productImportHelp =>
      'กรอกข้อมูลในไฟล์ตัวอย่างด้วย Excel หรือ Google ชีต บรรทัดละหนึ่งสินค้า แล้วบันทึกเป็น CSV คุณจะเห็นทุกรายการก่อนเพิ่มจริง ส่วนรูปและตัวเลือกสินค้าเพิ่มภายหลังได้ทีละรายการ';

  @override
  String get productImportGetTemplate => 'รับไฟล์ตัวอย่าง';

  @override
  String get productImportChooseFile => 'เลือกไฟล์';

  @override
  String get productImportTemplate =>
      'ชื่อสินค้า,รายละเอียด,หมวดหมู่,ราคา,สต็อก\nกระเป๋าผ้า,ผ้าฝ้ายหนา มีช่องด้านใน,แฟชั่น,290,25\nโคมไฟตั้งโต๊ะ,\"แสงอุ่น ปรับได้ 3 ระดับ\",อิเล็กทรอนิกส์,\"1,290.50\",10\n';

  @override
  String productImportReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เพิ่มได้ $count รายการ',
      zero: 'ยังไม่มีสินค้าที่เพิ่มได้',
    );
    return '$_temp0';
  }

  @override
  String productImportAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เพิ่มสินค้าแล้ว $count รายการ',
      zero: 'ไม่มีสินค้าที่ถูกเพิ่ม',
    );
    return '$_temp0';
  }

  @override
  String productImportAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เพิ่มสินค้า $count รายการ',
    );
    return '$_temp0';
  }

  @override
  String productImportRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'มี $count บรรทัดที่ต้องแก้ไขและจะไม่ถูกเพิ่ม แก้ในไฟล์แล้วเลือกไฟล์อีกครั้ง',
    );
    return '$_temp0';
  }

  @override
  String productImportRow(int row) {
    return 'บรรทัดที่ $row';
  }

  @override
  String productImportColumn(String column) {
    String _temp0 = intl.Intl.selectLogic(column, {
      'name': 'ชื่อสินค้า',
      'description': 'รายละเอียด',
      'category': 'หมวดหมู่',
      'price': 'ราคา',
      'stock': 'สต็อก',
      'other': '$column',
    });
    return '$_temp0';
  }

  @override
  String productImportRequired(String column) {
    return 'ไม่ได้กรอก$column';
  }

  @override
  String productImportTooLong(String column) {
    return '$columnยาวเกินไป';
  }

  @override
  String productImportOther(String column) {
    return 'ใช้$columnนี้ไม่ได้';
  }

  @override
  String get productImportUnknownCategory => 'ไม่มีหมวดหมู่นี้ ดูรายชื่อได้ในแบบฟอร์มสินค้า';

  @override
  String get productImportInvalidPrice => 'กรอกราคาเป็นตัวเลขตั้งแต่ 1 ถึง 1,000,000 เช่น 1290.50';

  @override
  String get productImportInvalidStock => 'กรอกสต็อกเป็นจำนวนเต็มตั้งแต่ 0 ถึง 1,000,000';

  @override
  String get productImportDuplicate => 'ชื่อนี้ซ้ำกับบรรทัดก่อนหน้า';

  @override
  String get productImportAlreadyInShop => 'ร้านของคุณมีสินค้าชื่อนี้แล้ว';

  @override
  String get productImportUnreadable => 'อ่านไฟล์นี้ไม่ได้ กรุณาบันทึกเป็น CSV แล้วลองอีกครั้ง';

  @override
  String get productImportEmpty => 'ไม่มีสินค้าในไฟล์';

  @override
  String get productImportColumns => 'บรรทัดแรกต้องมีหัวคอลัมน์เหมือนไฟล์ที่ดาวน์โหลด';

  @override
  String get productImportTooManyRows => 'ไฟล์ใหญ่เกินไป กรุณาแบ่งเป็นหลายไฟล์';

  @override
  String get recommendedForYou => 'แนะนำสำหรับคุณ';

  @override
  String get boughtTogether => 'มักซื้อด้วยกัน';

  @override
  String get similarProducts => 'สินค้าที่คล้ายกัน';

  @override
  String get parcelPickedUp => 'ขนส่งรับพัสดุแล้ว';

  @override
  String get parcelInTransit => 'อยู่ระหว่างขนส่ง';

  @override
  String get parcelOutForDelivery => 'กำลังนำส่ง';

  @override
  String get parcelFollowedAutomatically =>
      'ติดตามอัตโนมัติ: คำสั่งซื้อจะเปลี่ยนเป็นได้รับสินค้าแล้วเอง';

  @override
  String get sellerReviewsTab => 'รีวิว';

  @override
  String get sellerReviewsUnreplied => 'รอการตอบกลับ';

  @override
  String get sellerReviewsAll => 'ทั้งหมด';

  @override
  String get noUnrepliedReviews => 'ตอบกลับรีวิวครบแล้ว';

  @override
  String get noSellerReviews => 'รีวิวสินค้าของคุณจะแสดงที่นี่';

  @override
  String get replyToReview => 'ตอบกลับ';

  @override
  String get editReply => 'แก้ไขคำตอบกลับ';

  @override
  String get removeReply => 'ลบคำตอบกลับ';

  @override
  String get replyFieldLabel => 'คำตอบกลับของคุณ (ทุกคนเห็น)';

  @override
  String get replySaved => 'บันทึกคำตอบกลับแล้ว ทุกคนเห็นได้';

  @override
  String get replyRemoved => 'ลบคำตอบกลับแล้ว';

  @override
  String get shopReplyLabel => 'คำตอบกลับจากร้าน';

  @override
  String get adminRemoveReplyTitle => 'ลบคำตอบกลับของร้านหรือไม่';

  @override
  String get adminRemoveReplyMessage =>
      'รีวิวยังอยู่แต่ไม่มีคำตอบกลับ ร้านจะได้รับแจ้งเหตุผล และการลบจะถูกบันทึกไว้';

  @override
  String get adminReviewReplyRemoved => 'ลบคำตอบกลับแล้วและแจ้งร้านแล้ว';

  @override
  String get contentRemovedReplyTitle => 'คำตอบกลับรีวิวของคุณถูกลบ';

  @override
  String get buyAgain => 'ซื้ออีกครั้ง';

  @override
  String get buyAgainNothingTitle => 'ตอนนี้ไม่มีสินค้าจากคำสั่งซื้อนี้ให้ซื้อ';

  @override
  String get buyAgainSomeTitle => 'สินค้าบางรายการเพิ่มไม่ได้';

  @override
  String get buyAgainSoldOut => 'สินค้าหมด';

  @override
  String get buyAgainUnavailable => 'เลิกขายแล้ว';

  @override
  String buyAgainFewerLeft(int added, int requested) {
    return 'เพิ่มได้ $added จาก $requested ชิ้น เพราะสินค้าเหลือไม่พอ';
  }

  @override
  String get buyAgainOpenCart => 'เปิดตะกร้า';

  @override
  String get close => 'ปิด';

  @override
  String shopOnHolidayUntil(String date) {
    return 'ร้านนี้หยุดพัก จะเปิดรับคำสั่งซื้ออีกครั้งวันที่ $date';
  }

  @override
  String namedShopOnHolidayUntil(String shop, String date) {
    return '$shop หยุดพัก จะเปิดรับคำสั่งซื้ออีกครั้งวันที่ $date';
  }

  @override
  String get shopHolidayCheckoutHelp => 'กลับไปนำสินค้าของร้านนี้ออก เพื่อสั่งซื้อรายการอื่นตอนนี้';

  @override
  String get shopOnHolidayError =>
      'มีร้านในคำสั่งซื้อนี้หยุดพัก จะรับคำสั่งซื้อเมื่อร้านกลับมาเปิด';

  @override
  String get shopHolidayTitle => 'หยุดร้าน';

  @override
  String get shopHolidayHelp =>
      'ร้านและสินค้ายังแสดงอยู่ แต่จะสั่งซื้อไม่ได้จนกว่าร้านจะกลับมาเปิด คำสั่งซื้อที่มีอยู่แล้วยังต้องจัดส่ง';

  @override
  String get shopHolidayStart => 'ปิดร้านชั่วคราว';

  @override
  String get shopHolidayEnd => 'เปิดร้านตอนนี้';

  @override
  String get shopHolidayReturnDate => 'วันแรกที่เปิดรับคำสั่งซื้ออีกครั้ง';

  @override
  String get shopHolidayMessageTitle => 'ข้อความถึงลูกค้า';

  @override
  String get shopHolidayMessageLabel => 'ข้อความ (ไม่บังคับ)';

  @override
  String get clearSearch => 'ล้างคำค้นหา';

  @override
  String get clearRecentSearches => 'ล้างประวัติการค้นหา';

  @override
  String get searchKindCategory => 'หมวดหมู่';

  @override
  String get searchKindShop => 'ร้านค้า';

  @override
  String get productFilesMenu => 'ไฟล์สินค้า';

  @override
  String get productUpdateTitle => 'แก้ราคาและสต็อกจากไฟล์';

  @override
  String get productUpdateHelp =>
      'ดาวน์โหลดสินค้าของคุณ แก้คอลัมน์ price และ stock ใน Excel หรือ Google Sheets แล้วบันทึกเป็น CSV อย่าแก้คอลัมน์อื่น คุณจะเห็นทุกการเปลี่ยนแปลงก่อนบันทึก';

  @override
  String get productUpdateDownload => 'ดาวน์โหลดสินค้าของฉัน';

  @override
  String get productUpdateChooseFile => 'เลือกไฟล์ที่แก้แล้ว';

  @override
  String productUpdateReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count รายการเปลี่ยน ยังไม่ได้บันทึก',
      zero: 'ไม่มีอะไรเปลี่ยน',
    );
    return '$_temp0';
  }

  @override
  String productUpdateSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'บันทึกแล้ว $count รายการ',
      zero: 'ไม่มีอะไรเปลี่ยน',
    );
    return '$_temp0';
  }

  @override
  String productUpdateSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'บันทึก $count รายการ');
    return '$_temp0';
  }

  @override
  String productUpdatePriceChange(String from, String to) {
    return 'ราคา $from → $to';
  }

  @override
  String productUpdateStockChange(int from, int to) {
    return 'สต็อก $from → $to';
  }

  @override
  String get productUpdateUnknownProduct => 'ร้านของคุณไม่มีสินค้านี้ อย่าแก้คอลัมน์รหัส';

  @override
  String productUpdateStockMoved(String stock) {
    return 'ตอนนี้สต็อกคือ $stock เพราะมีการขายหรือเติมสินค้าหลังดาวน์โหลด';
  }

  @override
  String get orderEmailsTitle => 'อีเมลคำสั่งซื้อ';

  @override
  String get orderEmailsBody =>
      'อีเมลเมื่อคำสั่งซื้อชำระเงิน จัดส่ง ส่งถึง หรือคืนเงินแล้ว ส่งเมื่อคุณยืนยันอีเมลแล้ว';

  @override
  String get reviewHelpful => 'มีประโยชน์';

  @override
  String reviewHelpfulCount(int count) {
    return 'มีประโยชน์ ($count)';
  }

  @override
  String get reviewOrderNewest => 'ล่าสุด';

  @override
  String get reviewOrderHelpful => 'มีประโยชน์ที่สุด';

  @override
  String get reviewOwnVote => 'คุณโหวตรีวิวของตัวเองหรือรีวิวสินค้าของคุณไม่ได้';

  @override
  String joinedFacts(String first, String second) {
    return '$first · $second';
  }

  @override
  String adminRemovePhotoNumber(int number) {
    return 'ลบรูปที่ $number';
  }

  @override
  String adminReportReasons(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count รายงาน');
    return '$_temp0: $reasons';
  }

  @override
  String checkoutCount(int count) {
    return 'ชำระเงิน ($count)';
  }

  @override
  String nextStatusCheckAt(String time) {
    return 'ตรวจสอบสถานะครั้งถัดไป: $time';
  }

  @override
  String orderShipToName(String name) {
    return 'จัดส่งถึง: $name';
  }

  @override
  String flashSalePercentOff(int percent) {
    return 'แฟลชเซล -$percent%';
  }

  @override
  String couponUses(int used, String limit) {
    return '$used/$limit ใช้แล้ว';
  }

  @override
  String couponEnds(String date) {
    return 'สิ้นสุด $date';
  }

  @override
  String percentOff(int percent) {
    return 'ส่วนลด $percent%';
  }

  @override
  String get ratingFourUp => '4 ดาวขึ้นไป';

  @override
  String amountOff(String amount) {
    return 'ส่วนลด $amount';
  }

  @override
  String get saveForLater => 'เก็บไว้ซื้อภายหลัง';

  @override
  String savedForLater(int count) {
    return 'เก็บไว้ซื้อภายหลัง ($count)';
  }

  @override
  String savedQuantity(int count) {
    return 'จำนวน $count ชิ้น';
  }

  @override
  String get moveToCart => 'ย้ายไปตะกร้า';

  @override
  String removeSaved(String name) {
    return 'ลบ $name ออกจากรายการที่เก็บไว้';
  }

  @override
  String get savedItemsFull => 'เก็บไว้ซื้อภายหลังได้สูงสุด 50 รายการ กรุณาลบบางรายการก่อน';

  @override
  String get stockForecastTitle => 'สต็อกอยู่ได้อีกกี่วัน';

  @override
  String get stockForecastHelp =>
      'คำนวณจากยอดขาย 30 วันล่าสุด เรียงจากที่จะหมดก่อน สินค้าที่ยังไม่มียอดขายจะไม่แสดง';

  @override
  String stockForecastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'อยู่ได้อีกประมาณ $days วัน',
      zero: 'จะหมดภายใน 1 วัน',
    );
    return '$_temp0';
  }

  @override
  String stockForecastPace(int stock, int units, int days) {
    return 'เหลือ $stock ชิ้น · ขายได้ $units ชิ้นใน $days วัน';
  }

  @override
  String get stockForecastEmpty => 'ยังไม่มีข้อมูลให้คาดการณ์';

  @override
  String get stockForecastEmptyMessage => 'สินค้าจะแสดงที่นี่เมื่อเริ่มขายได้';

  @override
  String get stockAlertAdd => 'ตั้งแจ้งเตือนสต็อกใกล้หมด';

  @override
  String stockAlertAt(int count) {
    return 'แจ้งเตือนเมื่อเหลือ $count ชิ้นหรือน้อยกว่า';
  }

  @override
  String get stockAlertTitle => 'แจ้งเตือนสต็อกใกล้หมด';

  @override
  String stockAlertHelp(String product) {
    return 'คุณจะได้รับแจ้งเตือนหนึ่งครั้งเมื่อ $product ใกล้หมด โดยนับแยกแต่ละขนาดหรือสี';
  }

  @override
  String get stockAlertLimit => 'จำนวนที่เหลือ';

  @override
  String get stockAlertInvalid => 'กรอกตัวเลข 1 ถึง 9999';

  @override
  String get stockAlertOff => 'ปิดการแจ้งเตือน';

  @override
  String get stockAlertSave => 'บันทึก';

  @override
  String get stockAlertSaved => 'บันทึกการแจ้งเตือนสต็อกแล้ว';

  @override
  String get lowStockNoticeTitle => 'สต็อกใกล้หมด';

  @override
  String lowStockNoticeBody(String product, String left) {
    return '$product เหลือ $left';
  }

  @override
  String get quickRepliesTitle => 'ข้อความตอบกลับด่วน';

  @override
  String get quickRepliesHelp => 'แตะเพื่อใส่ลงในข้อความของคุณ';

  @override
  String get quickRepliesEmpty =>
      'บันทึกคำตอบสั้น ๆ ที่ใช้บ่อย แล้วแตะครั้งเดียวเพื่อใส่ลงในข้อความ';

  @override
  String get quickReplyAdd => 'เพิ่มข้อความตอบกลับด่วน';

  @override
  String get quickReplyEdit => 'แก้ไข';

  @override
  String get quickReplyMenu => 'แก้ไขหรือลบ';

  @override
  String get quickReplyLabel => 'ข้อความตอบกลับ';

  @override
  String get quickReplyHint => 'มีสินค้าพร้อมส่งค่ะ';

  @override
  String get quickReplyEmpty => 'กรุณาพิมพ์ข้อความก่อน';

  @override
  String get downloadOrders => 'ดาวน์โหลดคำสั่งซื้อ';

  @override
  String get downloadOrdersDays => 'คำสั่งซื้อในช่วงวันที่';

  @override
  String get downloadOrdersSave => 'ดาวน์โหลด';

  @override
  String get downloadOrdersFewerDays =>
      'เลือกช่วงวันให้สั้นลง ไม่เกินหนึ่งปีและ 5,000 คำสั่งซื้อต่อไฟล์';

  @override
  String get packingSlip => 'ใบจัดสินค้า';

  @override
  String get packingSlipUnavailable =>
      'ใบจัดสินค้ามีเฉพาะคำสั่งซื้อที่ชำระเงินแล้ว และไม่ได้ยกเลิกหรือคืนเงิน';

  @override
  String get devicesTitle => 'อุปกรณ์ที่เข้าสู่ระบบ';

  @override
  String get devicesHelp =>
      'บัญชีของคุณเข้าสู่ระบบอยู่บนอุปกรณ์เหล่านี้ หากไม่รู้จักอุปกรณ์ใด ให้ออกจากระบบอุปกรณ์นั้นและเปลี่ยนรหัสผ่าน';

  @override
  String get deviceUnknown => 'อุปกรณ์ที่ไม่ทราบชื่อ';

  @override
  String get deviceThisOne => 'อุปกรณ์นี้';

  @override
  String deviceLastUsed(String time) {
    return 'ใช้ล่าสุด $time';
  }

  @override
  String deviceSignedIn(String time) {
    return 'เข้าสู่ระบบเมื่อ $time';
  }

  @override
  String get devicesSignOut => 'ออกจากระบบ';

  @override
  String devicesSignOutOne(String name) {
    return 'ออกจากระบบ $name หรือไม่';
  }

  @override
  String get devicesSignOutBody =>
      'อุปกรณ์จะต้องเข้าสู่ระบบด้วยรหัสผ่านอีกครั้ง และจะไม่ได้รับการแจ้งเตือนอีก';

  @override
  String get devicesSignOutOthers => 'ออกจากระบบอุปกรณ์อื่นทั้งหมด';

  @override
  String get devicesSignOutOthersConfirm => 'ออกจากระบบอุปกรณ์อื่นทั้งหมดหรือไม่';

  @override
  String get devicesSignedOut => 'ออกจากระบบแล้ว';

  @override
  String reviewFilterStars(int stars, int count) {
    return '$stars ดาว, $count รีวิว';
  }

  @override
  String reviewFilterPhotos(int count) {
    return 'มีรูปภาพ ($count)';
  }

  @override
  String get reviewFilterEmpty => 'ไม่มีรีวิวที่ตรงกับตัวเลือกนี้';

  @override
  String get reviewFilterClear => 'ดูรีวิวทั้งหมด';

  @override
  String get ordersSearchHint => 'สินค้า ร้านค้า หรือเลขคำสั่งซื้อ';

  @override
  String get shopOrdersSearchHint => 'สินค้า ลูกค้า เลขคำสั่งซื้อ หรือเลขพัสดุ';

  @override
  String get orderGroupAll => 'ทั้งหมด';

  @override
  String get orderGroupToPay => 'รอชำระเงิน';

  @override
  String get orderGroupToShip => 'รอจัดส่ง';

  @override
  String get ordersNoMatch => 'ไม่พบคำสั่งซื้อที่ตรงกัน';

  @override
  String get ordersNoMatchMessage => 'ลองใช้คำค้นหรือสถานะอื่น';

  @override
  String get ordersShowAll => 'ดูคำสั่งซื้อทั้งหมด';

  @override
  String get newSignInTitle => 'มีการเข้าสู่ระบบใหม่ในบัญชีของคุณ';

  @override
  String newSignInBody(String device) {
    return 'เข้าสู่ระบบบน $device หากไม่ใช่คุณ ให้เปลี่ยนรหัสผ่านและนำอุปกรณ์นั้นออกจากระบบ';
  }

  @override
  String get newSignInBodyUnknown =>
      'เข้าสู่ระบบบนอุปกรณ์ที่ไม่รู้จัก หากไม่ใช่คุณ ให้เปลี่ยนรหัสผ่านและนำอุปกรณ์นั้นออกจากระบบ';

  @override
  String get shopStatUnrated => 'ใหม่';

  @override
  String get hideProduct => 'ซ่อนจากร้าน';

  @override
  String get showProduct => 'แสดงในร้าน';

  @override
  String get productHiddenLabel => 'ซ่อนจากผู้ซื้ออยู่';

  @override
  String productHiddenDone(String name) {
    return 'ซ่อน $name แล้ว รีวิวและประวัติการขายยังอยู่';
  }

  @override
  String productShownDone(String name) {
    return '$name กลับมาอยู่ในร้านแล้ว';
  }

  @override
  String get chatSendPhoto => 'ส่งรูปภาพ';

  @override
  String get chatSendPhotoTitle => 'ส่งรูปนี้หรือไม่';

  @override
  String get chatPhoto => 'รูปภาพ';

  @override
  String get chatPhotoSent => 'ส่งรูปภาพ';

  @override
  String get offlineNotice =>
      'ไม่มีการเชื่อมต่อ กำลังแสดงข้อมูลที่โหลดไว้ก่อนหน้า และจะซื้อได้อีกครั้งเมื่อเชื่อมต่อแล้ว';

  @override
  String get offlineCheck => 'ตรวจสอบอีกครั้ง';

  @override
  String get staffTitle => 'พนักงานร้าน';

  @override
  String get staffPeopleTab => 'รายชื่อ';

  @override
  String get staffActivityTab => 'กิจกรรม';

  @override
  String get staffIntro =>
      'พนักงานช่วยดูแลร้านด้วยบัญชีของตนเอง คุณเป็นผู้กำหนดว่าแต่ละคนทำอะไรได้บ้าง';

  @override
  String get staffInvite => 'เชิญพนักงาน';

  @override
  String get staffSendInvitation => 'ส่งคำเชิญ';

  @override
  String get staffInviteHint =>
      'กรอกอีเมลของบัญชีผู้ที่ต้องการเชิญ ผู้ได้รับเชิญจะตอบรับได้ในแอปที่หน้าบัญชี เมื่อยืนยันอีเมลนั้นแล้ว';

  @override
  String get staffPermissionProducts => 'สินค้าและสต็อก';

  @override
  String get staffPermissionOrders => 'คำสั่งซื้อและการคืนสินค้า';

  @override
  String get staffPermissionCustomers => 'แชท คำถาม และรีวิว';

  @override
  String get staffOwnerOnly =>
      'การรับเงิน ยอดขาย คูปอง แฟลชเซล หน้าร้าน และการจัดการพนักงานเป็นของคุณเท่านั้น';

  @override
  String get staffWaiting => 'ยังไม่ตอบรับคำเชิญ';

  @override
  String get staffInvited => 'ส่งคำเชิญแล้ว';

  @override
  String get staffSaved => 'บันทึกสิทธิ์แล้ว';

  @override
  String get staffRemoved => 'นำออกจากร้านแล้ว';

  @override
  String get staffRemoveTitle => 'นำออกจากร้านหรือไม่';

  @override
  String staffRemoveBody(String email) {
    return '$email จะเข้าถึงร้านไม่ได้ทันที';
  }

  @override
  String get staffActivityEmpty => 'ยังไม่มีกิจกรรม';

  @override
  String get staffActivityHint => 'สิ่งที่พนักงานทำให้ร้านจะแสดงที่นี่เป็นเวลา 90 วัน';

  @override
  String staffAction(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'product_created': 'เพิ่มสินค้า',
      'product_updated': 'แก้ไขสินค้า',
      'product_deleted': 'ลบสินค้า',
      'quantity_discount_changed': 'แก้ไขส่วนลดซื้อหลายชิ้น',
      'product_copied': 'คัดลอกสินค้า',
      'product_hidden': 'ซ่อนสินค้า',
      'product_shown': 'แสดงสินค้าที่ซ่อนไว้',
      'products_imported': 'เพิ่มสินค้าจากไฟล์',
      'products_downloaded': 'ดาวน์โหลดไฟล์สินค้า',
      'products_file_updated': 'แก้ไขสินค้าด้วยไฟล์',
      'products_changed': 'แก้ไขสินค้าหลายรายการ',
      'stock_alert_changed': 'แก้ไขการแจ้งเตือนสต็อกต่ำ',
      'orders_downloaded': 'ดาวน์โหลดคำสั่งซื้อ',
      'orders_shipped': 'จัดส่งหลายคำสั่งซื้อ',
      'packing_slip_downloaded': 'ดาวน์โหลดใบแพ็กสินค้า',
      'order_updated': 'อัปเดตคำสั่งซื้อ',
      'return_approved': 'อนุมัติการคืนสินค้า',
      'return_rejected': 'ปฏิเสธการคืนสินค้า',
      'return_received': 'ได้รับสินค้าที่คืน',
      'replacement_sent': 'ส่งสินค้าทดแทน',
      'return_restocked': 'นำสินค้าที่คืนกลับเข้าสต็อก',
      'shop_sections_changed': 'จัดหน้าร้านใหม่',
      'auto_reply_changed': 'แก้ไขข้อความตอบกลับอัตโนมัติ',
      'quick_replies_changed': 'แก้ไขข้อความตอบกลับด่วน',
      'question_answered': 'ตอบคำถาม',
      'review_replied': 'ตอบกลับรีวิว',
      'review_reply_removed': 'ลบคำตอบกลับรีวิว',
      'message_sent': 'ส่งข้อความแชท',
      'chat_blocked': 'บล็อกแชท',
      'chat_unblocked': 'เลิกบล็อกแชท',
      'other': '$action',
    });
    return '$_temp0';
  }

  @override
  String get shopWorkTitle => 'งานร้านค้า';

  @override
  String shopWorkAt(String shop) {
    return 'คุณทำงานให้ร้าน $shop';
  }

  @override
  String shopWorkInvitation(String shop) {
    return 'ร้าน $shop เชิญคุณช่วยดูแลร้าน';
  }

  @override
  String shopWorkMay(String permissions) {
    return 'สิ่งที่คุณดูแลได้: $permissions';
  }

  @override
  String get shopWorkLogged => 'เจ้าของร้านเห็นสิ่งที่คุณทำให้ร้าน พร้อมชื่อและอีเมลของคุณ';

  @override
  String get shopWorkLeave => 'เลิกทำงานให้ร้านนี้';

  @override
  String get shopWorkAccept => 'ตอบรับ';

  @override
  String get shopWorkDecline => 'ปฏิเสธ';

  @override
  String get shopWorkEmpty => 'ยังไม่มีร้าน';

  @override
  String get shopWorkEmptyHint => 'คำเชิญจากร้านค้าจะแสดงที่นี่เมื่อยืนยันอีเมลแล้ว';

  @override
  String get staffExistsError => 'บุคคลนี้ได้รับเชิญหรือเป็นพนักงานของร้านอยู่แล้ว';

  @override
  String get staffLimitError => 'ร้านหนึ่งมีพนักงานได้ไม่เกิน 20 คน รวมคำเชิญ';

  @override
  String get invalidStaffError => 'กรอกอีเมลของผู้อื่นและเลือกสิ่งที่ทำได้';

  @override
  String get staffNotAllowedError => 'ผู้ขายและผู้ที่ทำงานให้ร้านอื่นอยู่แล้วเข้าร่วมอีกร้านไม่ได้';

  @override
  String get staffPermissionError => 'เจ้าของร้านไม่ได้อนุญาตให้ทำสิ่งนี้';

  @override
  String get staffSave => 'บันทึก';

  @override
  String get checkoutNoteTitle => 'ข้อความถึงร้านค้า (ไม่บังคับ)';

  @override
  String get checkoutNoteHint => 'เช่น ฝากไว้ที่ป้อมยาม';

  @override
  String get orderCustomerNote => 'ข้อความถึงร้านค้า';

  @override
  String get invalidOrderNoteError => 'ข้อความถึงร้านค้ายาวได้ไม่เกิน 300 ตัวอักษร';

  @override
  String get reviewRemindersTitle => 'เตือนให้เขียนรีวิว';

  @override
  String get reviewRemindersBody => 'เตือนหนึ่งครั้งต่อคำสั่งซื้อ หลังได้รับสินค้าสามวัน';

  @override
  String get reviewReminderNoticeTitle => 'ให้คะแนนสินค้าที่ซื้อ';

  @override
  String reviewReminderNoticeBody(String product) {
    return 'คุณชอบ $product ไหม รีวิวของคุณช่วยผู้ซื้อคนอื่นได้';
  }

  @override
  String reviewReminderNoticeBodyMore(String product, int count) {
    return 'คุณชอบ $product และสินค้าอีก $count รายการไหม รีวิวของคุณช่วยผู้ซื้อคนอื่นได้';
  }

  @override
  String get cartRemindersTitle => 'เตือนสินค้าในตะกร้า';

  @override
  String get cartRemindersBody => 'เตือนหนึ่งครั้งเมื่อทิ้งตะกร้าไว้สามวัน';

  @override
  String get cartReminderNoticeTitle => 'ยังสนใจอยู่ไหม';

  @override
  String cartReminderNoticeBody(String product) {
    return '$product ยังอยู่ในตะกร้าของคุณ';
  }

  @override
  String cartReminderNoticeBodyMore(String product, int count) {
    return '$product และสินค้าอีก $count รายการยังอยู่ในตะกร้าของคุณ';
  }

  @override
  String get changeEmailTitle => 'เปลี่ยนอีเมล';

  @override
  String changeEmailIntro(String email) {
    return 'ตอนนี้คุณเข้าสู่ระบบด้วย $email เราจะส่งรหัส 6 หลักไปที่อีเมลใหม่ และจะเปลี่ยนให้เมื่อคุณกรอกรหัสแล้วเท่านั้น';
  }

  @override
  String get changeEmailNewLabel => 'อีเมลใหม่';

  @override
  String get changeEmailUnchanged => 'บัญชีของคุณใช้อีเมลนี้อยู่แล้ว';

  @override
  String get changeEmailTaken => 'มีบัญชีอื่นใช้อีเมลนี้แล้ว';

  @override
  String changeEmailCodeSent(String email) {
    return 'เราส่งรหัสไปที่ $email แล้ว รหัสใช้ได้ภายใน 10 นาที';
  }

  @override
  String get changeEmailTooSoon => 'ลองหลายครั้งเกินไป รอสักครู่แล้วลองใหม่';

  @override
  String changeEmailDone(String email) {
    return 'ต่อไปนี้ให้เข้าสู่ระบบด้วย $email';
  }

  @override
  String get emailChangedNoticeTitle => 'อีเมลของบัญชีคุณถูกเปลี่ยน';

  @override
  String emailChangedNoticeBody(String email) {
    return 'ตอนนี้บัญชีของคุณเข้าสู่ระบบด้วย $email หากไม่ใช่คุณ ให้เปลี่ยนรหัสผ่านและติดต่อฝ่ายช่วยเหลือ';
  }

  @override
  String get variantPhoto => 'รูปของตัวเลือกนี้ (ไม่บังคับ)';

  @override
  String get variantPhotoAddFirst => 'เพิ่มรูปสินค้าด้านล่างก่อน แล้วเลือกรูปที่ตรงกับตัวเลือกนี้';

  @override
  String variantPhotoNumber(int number) {
    return 'รูปที่ $number';
  }

  @override
  String get productStartTitle => 'เริ่มขาย';

  @override
  String get productStartNow => 'ทันที';

  @override
  String get productStartLater => 'ตั้งเวลา';

  @override
  String get productStartHelp =>
      'ผู้ซื้อจะยังไม่เห็นสินค้าก่อนเวลานี้ และผู้ติดตามร้านจะได้รับแจ้งเมื่อเริ่มขาย';

  @override
  String get productStartPassed => 'เลือกเวลาที่ยังมาไม่ถึง';

  @override
  String get productPlanStart => 'ตั้งเวลาเริ่มขาย';

  @override
  String get productChangeStart => 'เปลี่ยนเวลาเริ่มขาย';

  @override
  String productPlannedLabel(String time) {
    return 'เริ่มขาย $time';
  }

  @override
  String productPlannedDone(String name, String time) {
    return '$name จะเริ่มขาย $time';
  }

  @override
  String get voucherWalletTitle => 'คูปองของฉัน';

  @override
  String get voucherWalletEmpty => 'ยังไม่มีคูปองที่บันทึกไว้';

  @override
  String get voucherWalletEmptyBody => 'บันทึกคูปองจากหน้าร้านค้าไว้ใช้ตอนชำระเงิน';

  @override
  String get voucherSave => 'บันทึกคูปอง';

  @override
  String get voucherRemove => 'นำออกจากคูปองของฉัน';

  @override
  String get voucherSaved => 'บันทึกคูปองแล้ว';

  @override
  String get voucherRemoved => 'นำคูปองออกแล้ว';

  @override
  String voucherEnds(String time) {
    return 'ใช้ได้ถึง $time';
  }

  @override
  String voucherEndsSoon(String time) {
    return 'ใกล้หมดอายุ: $time';
  }

  @override
  String get voucherUpcoming => 'ยังไม่ถึงเวลาใช้';

  @override
  String get voucherUsed => 'ใช้แล้ว';

  @override
  String get voucherGone => 'ใช้ไม่ได้แล้ว';

  @override
  String get voucherExpired => 'หมดอายุแล้ว';

  @override
  String voucherMinSpend(String amount) {
    return 'ซื้อขั้นต่ำ $amount';
  }

  @override
  String get voucherFollowReward => 'สิทธิ์จากการติดตามร้าน';

  @override
  String get voucherWalletFull => 'บันทึกคูปองได้สูงสุด 50 ใบ โปรดนำออกก่อนหนึ่งใบ';

  @override
  String voucherSuggestion(String amount, String shop) {
    return 'ลด $amount ด้วยคูปองของคุณจาก $shop';
  }

  @override
  String get voucherUse => 'ใช้คูปอง';

  @override
  String get cancelReasonQuestion => 'ยกเลิกเพราะอะไร (ไม่บังคับ)';

  @override
  String get cancelReasonChangedMind => 'เปลี่ยนใจ';

  @override
  String get cancelReasonWrongItem => 'เลือกสินค้าผิด';

  @override
  String get cancelReasonWrongAddress => 'ที่อยู่ไม่ถูกต้อง';

  @override
  String get cancelReasonFoundCheaper => 'เจอราคาถูกกว่า';

  @override
  String get cancelReasonShippingCost => 'ค่าส่งแพงเกินไป';

  @override
  String get cancelReasonPaymentProblem => 'ชำระเงินไม่ได้';

  @override
  String get cancelReasonOther => 'อื่น ๆ';

  @override
  String get cancelReasonExpired => 'ไม่ได้ชำระเงินภายในเวลา';

  @override
  String get cancelReasonPaymentFailed => 'การชำระเงินถูกปฏิเสธ';

  @override
  String get cancelReasonNotGiven => 'ไม่ได้ระบุเหตุผล';

  @override
  String get cancelReasonsTitle => 'สาเหตุที่คำสั่งซื้อถูกยกเลิก';

  @override
  String get noCancelledOrdersInPeriod => 'ไม่มีคำสั่งซื้อที่ถูกยกเลิกในช่วงนี้';

  @override
  String get reviewsShowMore => 'ดูรีวิวเพิ่ม';

  @override
  String reviewCount(int count) {
    return '$count รีวิว';
  }

  @override
  String get copyProduct => 'คัดลอกสินค้า';

  @override
  String copyProductName(String name) {
    return '$name (สำเนา)';
  }

  @override
  String get copyProductDone => 'คัดลอกแล้ว สินค้าใหม่ถูกซ่อนไว้และยังไม่มีสต็อก';

  @override
  String get daysOffTitle => 'วันหยุดของร้าน';

  @override
  String get daysOffHelp =>
      'ร้านไม่เตรียมของในวันเหล่านี้ วันที่คาดว่าจะได้รับจึงข้ามไป ลูกค้ายังสั่งซื้อได้';

  @override
  String get daysOffAddDate => 'เพิ่มวันที่';

  @override
  String get daysOffRemoveDate => 'เอาวันที่นี้ออก';

  @override
  String daysOffShown(String days) {
    return 'ร้านไม่เตรียมของใน: $days';
  }

  @override
  String get chatAutoReplyTitle => 'ตอบกลับอัตโนมัติ';

  @override
  String get chatAutoReplyHelp =>
      'ส่งเมื่อลูกค้าทักมานอกเวลาทำการ ในวันหยุดของร้าน หรือช่วงปิดร้านชั่วคราว ไม่เกินหนึ่งครั้งใน 12 ชั่วโมงต่อแชท ข้อความของลูกค้ายังคงเป็นยังไม่ได้อ่าน';

  @override
  String get chatAutoReplySwitch => 'ตอบให้อัตโนมัติ';

  @override
  String get chatAutoReplyText => 'ข้อความตอบกลับ';

  @override
  String get chatAutoReplyHint => 'ขณะนี้ร้านปิดแล้ว จะตอบกลับในวันพรุ่งนี้';

  @override
  String chatAutoReplyOpens(String time) {
    return 'เปิด $time';
  }

  @override
  String chatAutoReplyCloses(String time) {
    return 'ปิด $time';
  }

  @override
  String get chatAutoReplyEmpty => 'เขียนข้อความตอบกลับก่อน';

  @override
  String get chatAutoReplyHoursInvalid => 'เวลาปิดต้องช้ากว่าเวลาเปิด';

  @override
  String get chatAutomatic => 'ตอบกลับอัตโนมัติ';

  @override
  String get chatAutoReplySave => 'บันทึก';

  @override
  String get specifications => 'รายละเอียดสินค้า';

  @override
  String get specificationsHelp =>
      'ข้อมูลที่ลูกค้ามักมองหา และใช้เปรียบเทียบสินค้าได้ จึงควรใช้ชื่อหัวข้อเดียวกันกับสินค้าที่คล้ายกัน';

  @override
  String get specificationSuggestions => 'วัสดุ,น้ำหนัก,ขนาด,ผลิตที่';

  @override
  String get specificationName => 'หัวข้อ';

  @override
  String get specificationValue => 'รายละเอียด';

  @override
  String get specificationAdd => 'อื่น ๆ';

  @override
  String get specificationRemove => 'ลบรายละเอียดนี้';

  @override
  String get specificationNameMissing => 'กรอกหัวข้อ';

  @override
  String get specificationNameTwice => 'มีหัวข้อนี้แล้ว';

  @override
  String get specificationValueMissing => 'กรอกรายละเอียด';

  @override
  String get sizeTable => 'ตารางไซส์';

  @override
  String get sizeTableHelp =>
      'ไม่บังคับ บรรทัดแรกเป็นชื่อคอลัมน์ จากนั้นบรรทัดละหนึ่งไซส์ คั่นแต่ละช่องด้วยเครื่องหมายจุลภาค หรือวางจากสเปรดชีตได้เลย';

  @override
  String get sizeTableHint => 'ไซส์, รอบอก (ซม.), ความยาว (ซม.)\nS, 90, 66\nM, 96, 68';

  @override
  String get sizeTableInvalid =>
      'ทุกบรรทัดต้องมีจำนวนช่องเท่ากัน มี 2 ถึง 8 คอลัมน์ ไม่เกิน 30 ไซส์ และช่องละไม่เกิน 30 ตัวอักษร';

  @override
  String get shopFeatured => 'สินค้าแนะนำของร้าน';

  @override
  String get shopSectionsTitle => 'จัดหน้าร้าน';

  @override
  String get shopSectionsIntro =>
      'ลูกค้าจะเห็นสินค้าแนะนำก่อน แล้วตามด้วยหมวดของร้านตามลำดับนี้ สินค้าที่ซ่อนไว้และหมวดที่ว่างจะไม่แสดง';

  @override
  String get shopSectionAdd => 'เพิ่มหมวด';

  @override
  String get shopSectionName => 'ชื่อหมวด';

  @override
  String get shopSectionRename => 'เปลี่ยนชื่อหมวด';

  @override
  String get shopSectionRemove => 'ลบหมวด';

  @override
  String get shopSectionRemoveBody => 'ลบเฉพาะหมวด สินค้าในหมวดยังอยู่ในร้าน';

  @override
  String get shopSectionMoveUp => 'เลื่อนขึ้น';

  @override
  String get shopSectionChoose => 'เลือกสินค้า';

  @override
  String shopSectionChosen(int count, int limit) {
    return 'เลือกแล้ว $count จาก $limit';
  }

  @override
  String get shopSectionHidden => 'ซ่อนอยู่';

  @override
  String get shopSectionEmpty => 'ยังไม่มีสินค้า';

  @override
  String get shopSectionSave => 'บันทึก';

  @override
  String get shopSectionNameMissing => 'กรอกชื่อหมวด';

  @override
  String get shopSectionNameTaken => 'มีหมวดชื่อนี้แล้ว';

  @override
  String get bundlesTitle => 'ชุดสินค้า';

  @override
  String get bundlesHint => 'ขายสินค้าด้วยกันในราคาที่ถูกลง';

  @override
  String get bundlesIntro =>
      'ลูกค้าที่ซื้อสินค้าครบทั้งชุดพร้อมกันจะจ่ายน้อยลง ร้านเป็นผู้ออกส่วนลด ระบบหักให้เองตอนชำระเงิน และไม่รวมกับแฟลชเซลหรือส่วนลดซื้อหลายชิ้น';

  @override
  String get bundleCreate => 'สร้างชุดสินค้า';

  @override
  String get bundleName => 'ชื่อชุดสินค้า';

  @override
  String get bundlePercent => 'ส่วนลดเป็นเปอร์เซ็นต์ (1-90)';

  @override
  String bundleProducts(int count) {
    return 'เลือกสินค้า ($count จาก 5)';
  }

  @override
  String get bundleInvalid => 'ใส่ชื่อ ส่วนลด 1 ถึง 90 เปอร์เซ็นต์ และเลือกสินค้า 2 ถึง 5 รายการ';

  @override
  String get bundleLimit => 'ร้านมีชุดสินค้าครบ 20 ชุดแล้ว กรุณาลบออกก่อน';

  @override
  String get bundleBroken => 'สินค้าในชุดถูกลบไปแล้ว จึงไม่มีใครซื้อชุดนี้ได้';

  @override
  String get bundleRemove => 'ลบชุดสินค้า';

  @override
  String get bundleRemoveBody =>
      'ลูกค้าจะซื้อชุดนี้ไม่ได้อีก คำสั่งซื้อที่สั่งไว้แล้วยังคงราคาเดิม';

  @override
  String bundleOfferTitle(String name, int percent) {
    return '$name (-$percent%)';
  }

  @override
  String bundleFromPrice(String price) {
    return 'เริ่มต้น $price';
  }

  @override
  String get bundleChooseOptions =>
      'เพิ่มสินค้าแต่ละชิ้นพร้อมตัวเลือกที่ต้องการลงตะกร้า ระบบจะหักส่วนลดตอนชำระเงิน';

  @override
  String get bundleAtCheckout => 'ระบบจะหักส่วนลดตอนชำระเงินเมื่อซื้อพร้อมกัน';

  @override
  String get bundleAddAll => 'เพิ่มทั้งชุดลงตะกร้า';

  @override
  String get bundleDiscount => 'ส่วนลดชุดสินค้า';

  @override
  String bundleLineDiscount(String amount) {
    return 'ส่วนลดชุดสินค้า $amount';
  }

  @override
  String get pointsTitle => 'คะแนนสะสม';

  @override
  String pointsBalance(int count) {
    return '$count คะแนน';
  }

  @override
  String pointsExpiring(int count, String date) {
    return '$count คะแนนจะหมดอายุวันที่ $date';
  }

  @override
  String pointsOwed(int count) {
    return 'มี $count คะแนนที่ใช้ไปแล้วก่อนคำสั่งซื้อจะได้รับเงินคืน คะแนนที่ได้ครั้งต่อไปจะหักส่วนนี้ก่อน';
  }

  @override
  String get pointsRules =>
      'ได้ 1 คะแนนต่อค่าสินค้าที่จ่ายทุก 100 บาท เมื่อพ้นกำหนดคืนสินค้า 14 วัน 1 คะแนนใช้แทน 1 บาท ได้ไม่เกินครึ่งหนึ่งของค่าสินค้าในแต่ละครั้ง คะแนนมีอายุ 1 ปี';

  @override
  String get pointsEarned => 'ได้จากคำสั่งซื้อ';

  @override
  String get pointsSpent => 'ใช้ตอนชำระเงิน';

  @override
  String get pointsReleased => 'คืนจากคำสั่งซื้อที่ไม่ได้ชำระเงิน';

  @override
  String get pointsReturned => 'คืนจากคำสั่งซื้อที่ได้รับเงินคืน';

  @override
  String get pointsTakenBack => 'หักคืนหลังได้รับเงินคืน';

  @override
  String pointsUse(int count) {
    return 'ใช้ $count คะแนน (-$count บาท)';
  }

  @override
  String get pointsUseHint => '1 คะแนนเท่ากับ 1 บาท ใช้ได้ไม่เกินครึ่งหนึ่งของค่าสินค้า';

  @override
  String get pointsUnavailable => 'ใช้คะแนนจำนวนนี้ไม่ได้แล้ว กรุณาตรวจสอบคะแนนแล้วลองใหม่';

  @override
  String get expiryRemindersTitle => 'เตือนก่อนหมดอายุ';

  @override
  String get expiryRemindersBody => 'เตือนหนึ่งครั้งก่อนคะแนนหรือคูปองที่เก็บไว้หมดอายุ';

  @override
  String get pointsExpiringNoticeTitle => 'คะแนนใกล้หมดอายุ';

  @override
  String pointsExpiringNoticeBody(String points, String day) {
    return 'คะแนนของคุณ $points คะแนนใกล้หมดอายุ ชุดแรกหมดวันที่ $day';
  }

  @override
  String get vouchersExpiringNoticeTitle => 'รีบใช้คูปองก่อนหมดอายุ';

  @override
  String vouchersExpiringNoticeBody(String code, String shop, String day) {
    return '$code จาก $shop หมดอายุวันที่ $day';
  }

  @override
  String vouchersExpiringNoticeBodyMore(String code, String shop, String day, int count) {
    return '$code จาก $shop หมดอายุวันที่ $day และอีก $count ใบใกล้หมดอายุ';
  }

  @override
  String get orderReceivedButton => 'ได้รับสินค้าแล้ว';

  @override
  String get orderReceivedTitle => 'ได้รับสินค้าครบแล้วใช่ไหม';

  @override
  String get orderReceivedBody =>
      'คำสั่งซื้อจะนับว่าจัดส่งถึงแล้ว คุณขอคืนสินค้าได้ภายใน 14 วันนับจากนี้ และเขียนรีวิวได้';

  @override
  String get orderReceivedNotYet => 'ยังไม่ได้รับ';

  @override
  String get orderReceivedYes => 'ได้รับแล้ว';

  @override
  String get orderReceivedDone => 'ขอบคุณ คำสั่งซื้อจัดส่งถึงแล้ว';

  @override
  String get orderNotShipped => 'ร้านยังไม่ได้ส่งคำสั่งซื้อนี้';

  @override
  String get orderReceivedNoticeTitle => 'ลูกค้าได้รับสินค้าแล้ว';

  @override
  String orderReceivedNoticeBody(String order) {
    return 'ลูกค้ายืนยันว่าได้รับคำสั่งซื้อ #$order แล้ว';
  }

  @override
  String shipBy(String day) {
    return 'ส่งภายใน $day';
  }

  @override
  String shipByLate(String day) {
    return 'ควรส่งภายใน $day';
  }

  @override
  String get shipDueNoticeTitle => 'คำสั่งซื้อที่ต้องส่งวันนี้';

  @override
  String shipDueNoticeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'มี $count คำสั่งซื้อที่ควรส่งภายในวันนี้',
    );
    return '$_temp0';
  }

  @override
  String get orderLateNoticeTitle => 'คำสั่งซื้อของคุณช้ากว่ากำหนด';

  @override
  String orderLateNoticeBody(String shop, String order) {
    return '$shop ยังไม่ได้ส่งคำสั่งซื้อ #$order คุณสอบถามร้านทางแชทได้';
  }

  @override
  String get changeProductsTitle => 'แก้ไขสินค้าหลายรายการ';

  @override
  String changeProductsAll(int count) {
    return 'เลือกทั้งหมด $count รายการที่แสดง';
  }

  @override
  String get changeProductsMove => 'เปลี่ยนหมวดหมู่';

  @override
  String changeProductsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'แก้ไขแล้ว $count รายการ',
      zero: 'สินค้าเป็นแบบนั้นอยู่แล้ว',
    );
    return '$_temp0';
  }

  @override
  String get wishlistShareTitle => 'แชร์รายการโปรด';

  @override
  String get wishlistShareExplain =>
      'สร้างลิงก์ไปยังสินค้าในรายการโปรดของคุณ ทุกคนที่มีลิงก์จะเห็นสินค้าเหล่านี้และสินค้าที่คุณเพิ่มภายหลัง โดยไม่แสดงชื่อและอีเมลของคุณ';

  @override
  String get wishlistShareOn =>
      'คุณกำลังแชร์รายการโปรดอยู่ ทุกคนที่มีลิงก์จะเห็นสินค้าในรายการ แต่ไม่เห็นชื่อหรืออีเมลของคุณ เมื่อหยุดแชร์แล้วลิงก์นี้จะใช้ไม่ได้อีก';

  @override
  String get wishlistShareStart => 'สร้างลิงก์และแชร์';

  @override
  String get wishlistShareSend => 'ส่งลิงก์';

  @override
  String get wishlistShareStop => 'หยุดแชร์';

  @override
  String get wishlistShareMessage => 'ลองดูรายการโปรดนี้';

  @override
  String get sharedWishlistTitle => 'รายการโปรดที่แชร์';

  @override
  String get sharedWishlistGone => 'รายการโปรดนี้ไม่ได้แชร์แล้ว';

  @override
  String get sharedWishlistGoneBody => 'ขอลิงก์ใหม่จากคนที่ส่งให้คุณ';

  @override
  String get sharedWishlistEmpty => 'ยังไม่มีสินค้าในรายการนี้';

  @override
  String get sharedWishlistEmptyBody => 'สินค้าจะแสดงที่นี่ทันทีที่ถูกเพิ่ม';

  @override
  String get cancelReasonOutOfStock => 'สินค้าหมด';

  @override
  String get cancelReasonCannotDeliver => 'ร้านจัดส่งไม่ได้';

  @override
  String get cancelReasonWrongPrice => 'ราคาไม่ถูกต้อง';

  @override
  String get cancelReasonCustomerAsked => 'ลูกค้าขอให้ยกเลิก';

  @override
  String get shopCancelBody =>
      'ลูกค้าจะได้เงินคืนเต็มจำนวน และสินค้าจะกลับเข้าสต็อกของร้าน เมื่อยกเลิกแล้วย้อนกลับไม่ได้';

  @override
  String get shopCancelQuestion => 'ยกเลิกเพราะอะไร ลูกค้าจะเห็นเหตุผลนี้';

  @override
  String get shopCancelStockHint =>
      'จำนวนสต็อกจะเพิ่มกลับเข้าไป หากไม่มีสินค้าแล้วให้แก้จำนวนภายหลัง';

  @override
  String get shopCancelConfirm => 'ยกเลิกและคืนเงิน';

  @override
  String get orderCancelClosed => 'ยกเลิกได้เฉพาะคำสั่งซื้อที่ชำระเงินแล้วและยังไม่ได้ส่ง';

  @override
  String get orderCancelledNoticeTitle => 'ร้านยกเลิกคำสั่งซื้อของคุณ';

  @override
  String orderCancelledNoticeBody(String shop, String order) {
    return '$shop ยกเลิกคำสั่งซื้อ #$order แล้ว คุณจะได้เงินคืนเต็มจำนวน';
  }

  @override
  String get shopCancelWhich => 'ยกเลิกสินค้าใดบ้าง';

  @override
  String get shopCancelSomeBody =>
      'ลูกค้าจะได้เงินคืนสำหรับสินค้าเหล่านี้ และสินค้าจะกลับเข้าสต็อกของร้าน ส่วนที่เหลือให้จัดส่งตามปกติ เมื่อยกเลิกแล้วย้อนกลับไม่ได้';

  @override
  String get orderPartCancelledNoticeTitle => 'ร้านยกเลิกสินค้าบางรายการในคำสั่งซื้อของคุณ';

  @override
  String orderPartCancelledNoticeBody(String shop, String order) {
    return '$shop ยกเลิกสินค้าบางรายการในคำสั่งซื้อ #$order คุณจะได้เงินคืนสำหรับสินค้าเหล่านั้น ส่วนที่เหลือยังจัดส่งตามปกติ';
  }

  @override
  String orderSplitFrom(String order) {
    return 'ซื้อในคำสั่งซื้อ #$order';
  }
}
