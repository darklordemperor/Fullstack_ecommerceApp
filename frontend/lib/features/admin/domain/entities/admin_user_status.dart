/// Account status the admin user list is narrowed to on the server
/// (`GET /admin/users?status=`).
enum AdminUserStatus {
  all('all'),
  active('active'),
  banned('banned'),
  admin('admin');

  const AdminUserStatus(this.apiValue);

  /// The `status` query value the API expects.
  final String apiValue;
}
