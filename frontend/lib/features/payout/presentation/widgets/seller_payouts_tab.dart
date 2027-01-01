import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/payout/domain/entities/payout_models.dart';
import 'package:ecommerce_frontend/features/payout/presentation/providers/payout_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The seller's money: pending, available and paid-out totals, the payout
/// account and the ledger of sales, refund reversals and payouts.
class SellerPayoutsTab extends ConsumerWidget {
  const SellerPayoutsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    ref.listen(payoutAccountEditorProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(context, friendlyError(next.error ?? StateError('Save failed'), l10n));
      }
      if (next.savedSerial != (previous?.savedSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, l10n.payoutAccountSaved);
      }
    });
    final summary = ref.watch(payoutSummaryProvider);
    final account = ref.watch(payoutAccountProvider.select((state) => state.value));
    final ledger = ref.watch(sellerLedgerProvider);
    final locale = ref.watch(moneyLocaleProvider);
    String baht(int satang) => (satang / 100).asCurrency(locale);
    final language = Localizations.localeOf(context).toLanguageTag();

    return summary.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(payoutSummaryProvider),
      ),
      data: (totals) => RefreshIndicator(
        onRefresh: () async {
          PayoutRefresh.all(ref.invalidate);
          await ref.read(payoutSummaryProvider.future);
        },
        child: AppSectionedList(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.md),
          leading: [
            PayoutTotals(
              pending: baht(totals.pendingSatang),
              available: baht(totals.availableSatang),
              paidOut: baht(totals.paidOutSatang),
              owed: totals.availableSatang < 0 ? baht(-totals.availableSatang) : null,
              terms: l10n.payoutTerms(
                (totals.commissionBps / 100).asDecimal(locale),
                totals.holdDays,
              ),
            ),
            AppSpace.gapMd,
            PayoutAccountCard(
              bankName: account?.bankName,
              accountName: account?.accountName,
              accountNumberMasked: account?.accountNumberMasked,
              onEdit: () => PayoutAccountDialog.open(
                context,
                bankName: account?.bankName ?? '',
                accountName: account?.accountName ?? '',
              ),
            ),
            AppSpace.gapMd,
            Text(
              l10n.payoutLedgerTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
            ),
            AppSpace.gapSm,
            ...switch (ledger) {
              AsyncValue(hasValue: true, requireValue: final page) => [
                if (page.items.isEmpty) Text(l10n.noPayoutActivity),
              ],
              AsyncValue(:final error?) => [
                AppErrorState(
                  message: friendlyError(error, l10n),
                  onRetry: () => ref.invalidate(sellerLedgerProvider),
                ),
              ],
              _ => const [Center(child: CircularProgressIndicator())],
            },
          ],
          itemCount: ledger.value?.items.length ?? 0,
          itemBuilder: (context, index) {
            final entry = ledger.requireValue.items[index];
            return LedgerEntryTile(
              key: AppWidgetKeys.payoutLedgerEntry(entry.id),
              title: LedgerEntryTile.titleFor(context, entry),
              breakdown: entry.isSale
                  ? l10n.ledgerBreakdown(
                      baht(entry.itemsSatang),
                      baht(entry.commissionSatang),
                      baht(entry.shippingSatang),
                    )
                  : null,
              net: baht(entry.netSatang),
              negative: entry.netSatang < 0,
              availableOn: entry.isSale && entry.availableAt.isAfter(.now())
                  ? l10n.ledgerAvailableOn(entry.availableAt.mediumDate(language))
                  : null,
            );
          },
          trailing: [
            if (ledger.value case final page?)
              AppLoadMoreFooter(
                hasMore: page.hasMore,
                loading: page.loadingMore,
                failed: page.loadMoreFailed,
                onLoadMore: () => ref.read(sellerLedgerProvider.notifier).loadMore(),
              ),
          ],
        ),
      ),
    );
  }
}

class PayoutTotals extends StatelessWidget {
  const PayoutTotals({
    required this.pending,
    required this.available,
    required this.paidOut,
    required this.owed,
    required this.terms,
    super.key,
  });

  final String pending;
  final String available;
  final String paidOut;

  /// The amount the seller owes, when the available balance is negative.
  final String? owed;
  final String terms;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            SizedBox(
              width: 160,
              child: AppStatTile(label: l10n.payoutPending, value: pending),
            ),
            SizedBox(
              width: 160,
              child: AppStatTile(
                key: AppWidgetKeys.payoutAvailable,
                label: l10n.payoutAvailable,
                value: available,
                accent: true,
              ),
            ),
            SizedBox(
              width: 160,
              child: AppStatTile(label: l10n.payoutPaidOut, value: paidOut),
            ),
          ],
        ),
        AppSpace.gapSm,
        Text(terms, style: theme.textTheme.bodySmall),
        if (owed case final amount?) ...[
          AppSpace.gapSm,
          Text(
            l10n.payoutOwed(amount),
            key: AppWidgetKeys.payoutOwed,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }
}

class PayoutAccountCard extends StatelessWidget {
  const PayoutAccountCard({
    required this.bankName,
    required this.accountName,
    required this.accountNumberMasked,
    required this.onEdit,
    super.key,
  });

  /// All null until the seller adds an account.
  final String? bankName;
  final String? accountName;
  final String? accountNumberMasked;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasAccount = accountNumberMasked != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              l10n.payoutAccountTitle,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: .w800),
            ),
            AppSpace.gapXs,
            if (hasAccount)
              Text('${bankName ?? ''} · ${accountName ?? ''} · ${accountNumberMasked ?? ''}')
            else
              Text(l10n.payoutAccountMissing),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: AppWidgetKeys.payoutAccountEditButton,
                onPressed: onEdit,
                child: Text(hasAccount ? l10n.payoutAccountChange : l10n.payoutAccountAdd),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LedgerEntryTile extends StatelessWidget {
  const LedgerEntryTile({
    required this.title,
    required this.breakdown,
    required this.net,
    required this.negative,
    required this.availableOn,
    super.key,
  });

  final String title;
  final String? breakdown;
  final String net;
  final bool negative;

  /// Set while a sale is still inside its hold.
  final String? availableOn;

  /// The line's title: the order for sales and reversals (its last eight
  /// characters, as order lists show it), the transfer reference for payouts.
  static String titleFor(BuildContext context, LedgerEntryModel entry) {
    final l10n = context.l10n;
    final order = switch (entry.orderId) {
      final id? when id.length > 8 => '#${id.substring(id.length - 8)}',
      final id? => '#$id',
      null => '',
    };
    return switch (entry.kind) {
      'refund_reversal' => l10n.ledgerReversal(order),
      'payout' => l10n.ledgerPayout(entry.reference ?? ''),
      _ => l10n.ledgerSale(order),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Wrap(
              alignment: .spaceBetween,
              spacing: AppSpace.sm,
              children: [
                Text(title, style: const TextStyle(fontWeight: .w800)),
                Text(
                  net,
                  style: TextStyle(
                    fontWeight: .w900,
                    color: negative ? theme.colorScheme.error : theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (breakdown case final text?) Text(text, style: muted),
            if (availableOn case final text?) Text(text, style: muted),
          ],
        ),
      ),
    );
  }
}

/// Adds or replaces the payout account. The number is never shown back in
/// full, so it is always entered again.
class PayoutAccountDialog extends ConsumerStatefulWidget {
  const PayoutAccountDialog({required this.bankName, required this.accountName, super.key});

  final String bankName;
  final String accountName;

  static Future<void> open(
    BuildContext context, {
    required String bankName,
    required String accountName,
  }) => showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: 'seller-payout-account'),
    builder: (_) => PayoutAccountDialog(bankName: bankName, accountName: accountName),
  );

  @override
  ConsumerState<PayoutAccountDialog> createState() => _PayoutAccountDialogState();
}

class _PayoutAccountDialogState extends ConsumerState<PayoutAccountDialog> {
  final formKey = GlobalKey<FormState>();
  late final bank = TextEditingController(text: widget.bankName);
  late final holder = TextEditingController(text: widget.accountName);
  final number = TextEditingController();

  @override
  void dispose() {
    bank.dispose();
    holder.dispose();
    number.dispose();
    super.dispose();
  }

  String? nameError(String? text) {
    final length = (text ?? '').trim().characters.length;
    return length < 2 || length > 80 ? context.l10n.payoutNameRule : null;
  }

  String? numberError(String? text) {
    final digits = (text ?? '').replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^\d{6,20}$').hasMatch(digits) ? null : context.l10n.payoutNumberRule;
  }

  Future<void> save() async {
    final context = this.context;
    if (!(formKey.currentState?.validate() ?? false)) return;
    final before = ref.read(payoutAccountEditorProvider).savedSerial;
    await ref
        .read(payoutAccountEditorProvider.notifier)
        .save(
          PayoutAccountDraft(
            bankName: bank.text,
            accountName: holder.text,
            accountNumber: number.text.replaceAll(RegExp(r'[\s-]'), ''),
          ),
        );
    if (!context.mounted) return;
    if (ref.read(payoutAccountEditorProvider).savedSerial != before) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saving = ref.watch(payoutAccountEditorProvider.select((state) => state.saving));
    return AlertDialog(
      title: Text(l10n.payoutAccountTitle),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: .min,
            children: [
              TextFormField(
                key: AppWidgetKeys.payoutBankField,
                controller: bank,
                decoration: InputDecoration(labelText: l10n.payoutBankName),
                validator: nameError,
              ),
              AppSpace.gapSm,
              TextFormField(
                key: AppWidgetKeys.payoutAccountNameField,
                controller: holder,
                decoration: InputDecoration(labelText: l10n.payoutAccountName),
                validator: nameError,
              ),
              AppSpace.gapSm,
              TextFormField(
                key: AppWidgetKeys.payoutAccountNumberField,
                controller: number,
                keyboardType: .number,
                decoration: InputDecoration(labelText: l10n.payoutAccountNumber),
                validator: numberError,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: AppWidgetKeys.payoutAccountSaveButton,
          onPressed: saving ? null : save,
          child: Text(MaterialLocalizations.of(context).saveButtonLabel),
        ),
      ],
    );
  }
}
