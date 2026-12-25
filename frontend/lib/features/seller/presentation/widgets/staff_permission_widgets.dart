import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

String staffPermissionLabel(AppLocalizations l10n, StaffPermission permission) =>
    switch (permission) {
      .products => l10n.staffPermissionProducts,
      .orders => l10n.staffPermissionOrders,
      .customers => l10n.staffPermissionCustomers,
    };

/// The permissions in one line, for lists.
String staffPermissionsText(AppLocalizations l10n, Set<StaffPermission> permissions) =>
    permissions.map((permission) => staffPermissionLabel(l10n, permission)).join(', ');

/// What the owner entered: the address, for an invitation, and what the
/// person can do.
typedef StaffDraft = ({String email, Set<StaffPermission> permissions});

/// Invites a person, or changes what [member] can do.
class StaffPermissionDialog extends StatefulWidget {
  const StaffPermissionDialog({super.key, this.member});

  final ShopStaffMember? member;

  static Future<StaffDraft?> show(BuildContext context, {ShopStaffMember? member}) =>
      showDialog<StaffDraft>(
        context: context,
        routeSettings: const RouteSettings(name: 'staff-permissions'),
        builder: (_) => StaffPermissionDialog(member: member),
      );

  @override
  State<StaffPermissionDialog> createState() => _StaffPermissionDialogState();
}

class _StaffPermissionDialogState extends State<StaffPermissionDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  late Set<StaffPermission> _permissions = {...?widget.member?.permissions};

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    Navigator.pop(context, (email: _email.text.trim(), permissions: _permissions));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final member = widget.member;
    return AlertDialog(
      scrollable: true,
      title: Text(member == null ? l10n.staffInvite : member.email),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            if (member == null) ...[
              Text(l10n.staffInviteHint),
              AppSpace.gapMd,
              TextFormField(
                controller: _email,
                keyboardType: .emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: l10n.email),
                validator: (value) =>
                    (value ?? '').trim().contains('@') ? null : l10n.validEmailRequired,
              ),
            ],
            for (final permission in StaffPermission.values)
              CheckboxListTile(
                contentPadding: .zero,
                value: _permissions.contains(permission),
                title: Text(staffPermissionLabel(l10n, permission)),
                onChanged: (allowed) => setState(
                  () => _permissions = {
                    for (final other in StaffPermission.values)
                      if (other == permission ? allowed ?? false : _permissions.contains(other))
                        other,
                  },
                ),
              ),
            Text(l10n.staffOwnerOnly, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _permissions.isEmpty ? null : _submit,
          child: Text(member == null ? l10n.staffSendInvitation : l10n.staffSave),
        ),
      ],
    );
  }
}
