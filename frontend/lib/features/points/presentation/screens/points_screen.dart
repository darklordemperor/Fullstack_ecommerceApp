import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The customer's loyalty points and how they changed (`/points`).
class PointsScreen extends ConsumerWidget {
  const PointsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.pointsTitle)),
      body: ref
          .watch(pointsWalletProvider)
          .when(
            loading: () => const AppSkeletonList(rows: 3),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(pointsWalletProvider),
            ),
            data: (wallet) => RefreshIndicator(
              onRefresh: () => ref.refresh(pointsWalletProvider.future),
              child: AppSectionedList(
                padding: const EdgeInsets.all(AppSpace.md),
                leading: [
                  PointsBalanceCard(wallet: wallet),
                  AppSpace.gapMd,
                ],
                itemCount: wallet.entries.length,
                itemBuilder: (context, index) => PointsEntryTile(entry: wallet.entries[index]),
              ),
            ),
          ),
    );
  }
}

/// How many points there are, when the next expire, and the rules.
class PointsBalanceCard extends StatelessWidget {
  const PointsBalanceCard({required this.wallet, super.key});

  final PointsWallet wallet;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final expiringAt = wallet.expiringAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(
              l10n.pointsBalance(wallet.balance),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: .w900),
            ),
            if (expiringAt != null)
              Text(l10n.pointsExpiring(wallet.expiringPoints, expiringAt.mediumDate(locale))),
            if (wallet.owed > 0) Text(l10n.pointsOwed(wallet.owed)),
            AppSpace.gapSm,
            Text(l10n.pointsRules),
          ],
        ),
      ),
    );
  }
}

/// One change of the points.
class PointsEntryTile extends StatelessWidget {
  const PointsEntryTile({required this.entry, super.key});

  final PointsEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final createdAt = entry.createdAt;
    return ListTile(
      title: Text(switch (entry.change) {
        .earned => l10n.pointsEarned,
        .spent => l10n.pointsSpent,
        .released => l10n.pointsReleased,
        .returned => l10n.pointsReturned,
        .takenBack => l10n.pointsTakenBack,
      }),
      subtitle: createdAt == null ? null : Text(createdAt.mediumDate(locale)),
      trailing: Text(
        entry.points > 0 ? '+${entry.points}' : '${entry.points}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
      ),
    );
  }
}
