/// One entry in the customer's address book (`/users/me/addresses`).
///
/// Entries converted from the legacy single free-text address have no phone
/// or structured location; [needsReview] marks them so the UI can ask the
/// customer to complete them. They are still accepted at checkout.
class AddressModel {
  const AddressModel({
    required this.id,
    required this.recipientName,
    required this.phone,
    required this.line1,
    this.line2 = '',
    this.subdistrict = '',
    this.district = '',
    this.province = '',
    this.postalCode = '',
    this.isDefault = false,
    this.needsReview = false,
  });

  final String id;
  final String recipientName;
  final String phone;
  final String line1;
  final String line2;
  final String subdistrict;
  final String district;
  final String province;
  final String postalCode;
  final bool isDefault;
  final bool needsReview;

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id'] as String? ?? '',
      recipientName: json['recipient_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      line1: json['line1'] as String? ?? '',
      line2: json['line2'] as String? ?? '',
      subdistrict: json['subdistrict'] as String? ?? '',
      district: json['district'] as String? ?? '',
      province: json['province'] as String? ?? '',
      postalCode: json['postal_code'] as String? ?? '',
      isDefault: json['is_default'] as bool? ?? false,
      needsReview: json['needs_review'] as bool? ?? false,
    );
  }

  /// One-line location without recipient or phone, as the API formats it.
  String get formatted => formatAddressLocation(
        line1: line1,
        line2: line2,
        subdistrict: subdistrict,
        district: district,
        province: province,
        postalCode: postalCode,
      );

  AddressDraft toDraft() => AddressDraft(
        recipientName: recipientName,
        phone: phone,
        line1: line1,
        line2: line2,
        subdistrict: subdistrict,
        district: district,
        province: province,
        postalCode: postalCode,
        isDefault: isDefault,
      );
}

/// Create/update body for an address-book entry.
class AddressDraft {
  const AddressDraft({
    this.recipientName = '',
    this.phone = '',
    this.line1 = '',
    this.line2 = '',
    this.subdistrict = '',
    this.district = '',
    this.province = '',
    this.postalCode = '',
    this.isDefault = false,
  });

  final String recipientName;
  final String phone;
  final String line1;
  final String line2;
  final String subdistrict;
  final String district;
  final String province;
  final String postalCode;
  final bool isDefault;

  Map<String, Object> toJson() => {
        'recipient_name': recipientName.trim(),
        'phone': AddressRules.normalizePhone(phone),
        'line1': line1.trim(),
        'line2': line2.trim(),
        'subdistrict': subdistrict.trim(),
        'district': district.trim(),
        'province': province.trim(),
        'postal_code': postalCode.trim(),
        'is_default': isDefault,
      };
}

/// Field rules mirroring the backend's `NormalizeAddressRequest`, so the form
/// rejects what the API would reject before a round trip.
abstract final class AddressRules {
  static final _thaiPhone = RegExp(r'^0[0-9]{8,9}$');
  static final _postalCode = RegExp(r'^[0-9]{5}$');
  static final _separators = RegExp(r'[\s\-().]');

  /// Strips separators and turns a +66 prefix into the local leading 0.
  static String normalizePhone(String phone) {
    final digits = phone.trim().replaceAll(_separators, '');
    return digits.startsWith('+66') ? '0${digits.substring(3)}' : digits;
  }

  static bool isValidPhone(String phone) => _thaiPhone.hasMatch(normalizePhone(phone));

  static bool isValidPostalCode(String postalCode) => _postalCode.hasMatch(postalCode.trim());
}

String formatAddressLocation({
  required String line1,
  String line2 = '',
  String subdistrict = '',
  String district = '',
  String province = '',
  String postalCode = '',
}) {
  final parts = [line1, line2, subdistrict, district]
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  final last = '${province.trim()} ${postalCode.trim()}'.trim();
  if (last.isNotEmpty) parts.add(last);
  return parts.join(', ');
}
