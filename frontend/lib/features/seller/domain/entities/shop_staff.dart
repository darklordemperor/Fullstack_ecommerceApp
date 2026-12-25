/// What a shop's owner can let staff do. The rest stays with the owner.
enum StaffPermission {
  products,
  orders,
  customers;

  static Set<StaffPermission> fromJson(Object? json) => {
    if (json is List<Object?>)
      for (final permission in values)
        if (json.contains(permission.name)) permission,
  };
}

/// A person who works for a shop, or is invited to.
class ShopStaffMember {
  const ShopStaffMember({
    required this.id,
    required this.shopName,
    required this.name,
    required this.email,
    required this.permissions,
    required this.active,
  });

  factory ShopStaffMember.fromJson(Map<String, dynamic> json) => ShopStaffMember(
    id: json['id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    permissions: StaffPermission.fromJson(json['permissions']),
    active: json['status'] == 'active',
  );

  final String id;
  final String shopName;

  /// Empty until the invitation is accepted.
  final String name;
  final String email;
  final Set<StaffPermission> permissions;
  final bool active;
}

/// The shop the user works for with their own account, and open invitations.
class ShopWork {
  const ShopWork({this.membership, this.invitations = const []});

  factory ShopWork.fromJson(Map<String, dynamic> json) => ShopWork(
    membership: json['membership'] == null
        ? null
        : .fromJson(.from(json['membership'] as Map<dynamic, dynamic>)),
    invitations: [
      for (final item in json['invitations'] as List<dynamic>? ?? const [])
        .fromJson(.from(item as Map<dynamic, dynamic>)),
    ],
  );

  final ShopStaffMember? membership;
  final List<ShopStaffMember> invitations;

  bool may(StaffPermission permission) => membership?.permissions.contains(permission) ?? false;
}

/// One thing a staff member did for the shop.
class StaffActivity {
  const StaffActivity({
    required this.id,
    required this.name,
    required this.action,
    required this.targetId,
    required this.createdAt,
  });

  factory StaffActivity.fromJson(Map<String, dynamic> json) => StaffActivity(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    action: json['action'] as String? ?? '',
    targetId: json['target_id'] as String? ?? '',
    createdAt: .parse(json['created_at'] as String),
  );

  final String id;
  final String name;
  final String action;
  final String targetId;
  final DateTime createdAt;
}
