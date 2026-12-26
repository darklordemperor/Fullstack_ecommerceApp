import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/presentation/providers/return_provider.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Returns and exchanges (`/returns`): the customer's own, or with [seller]
/// the shop's, each with the step the viewer can take next.
class ReturnsScreen extends ConsumerStatefulWidget {
  const ReturnsScreen({super.key, this.seller = false});

  final bool seller;

  @override
  ConsumerState<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends ConsumerState<ReturnsScreen> {
  ReturnQueue queue = .open;

  Future<void> _addPhoto(String returnId) async {
    final context = this.context;
    final picked = await ref.read(reviewPhotoPickerProvider).pick(context);
    if (picked == null || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).addPhoto(returnId, picked.bytes, picked.name);
  }

  Future<void> _shipBack(String returnId) async {
    final context = this.context;
    final parcel = await ReturnParcelDialog.show(context, context.l10n.returnAddTracking);
    if (parcel == null || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).shipBack(returnId, parcel);
  }

  Future<void> _approve(String returnId) async {
    final context = this.context;
    final l10n = context.l10n;
    final note = await ReturnNoteDialog.show(
      context,
      title: l10n.returnApprove,
      label: l10n.returnApproveNoteLabel,
      confirm: l10n.returnApprove,
    );
    if (note == null || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).approve(returnId, note);
  }

  Future<void> _reject(String returnId) async {
    final context = this.context;
    final l10n = context.l10n;
    final note = await ReturnNoteDialog.show(
      context,
      title: l10n.returnReject,
      label: l10n.returnRejectNoteLabel,
      confirm: l10n.returnReject,
      minLength: ReturnLimits.otherNoteMinLength,
    );
    if (note == null || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).reject(returnId, note);
  }

  Future<void> _shipReplacement(String returnId) async {
    final context = this.context;
    final parcel = await ReturnParcelDialog.show(context, context.l10n.returnShipReplacement);
    if (parcel == null || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).shipReplacement(returnId, parcel);
  }

  Future<void> _restock(String returnId) async {
    final context = this.context;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'return-restock-confirm'),
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.returnRestockTitle),
        content: Text(l10n.returnRestockMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: AppWidgetKeys.returnDialogSubmit,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.returnRestock),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(returnActionsProvider.notifier).restock(returnId);
  }

  /// The step this viewer can take on [request], if any.
  List<ReturnStep> _steps(ReturnRequestModel request, bool busy) {
    final l10n = context.l10n;
    ReturnStep button(
      String action,
      String label,
      VoidCallback onPressed, {
      bool primary = false,
    }) => ReturnStep(
      action: action,
      label: label,
      onPressed: busy ? null : onPressed,
      primary: primary,
    );

    if (!widget.seller) {
      return switch (request.status) {
        .requested => [
          if (request.takesPhotos)
            button('photo', l10n.returnAddPhoto, () => _addPhoto(request.id), primary: true),
          button(
            'cancel',
            l10n.returnCancel,
            () => ref.read(returnActionsProvider.notifier).cancel(request.id),
          ),
        ],
        .approved => [
          button('ship-back', l10n.returnAddTracking, () => _shipBack(request.id), primary: true),
        ],
        _ => const [],
      };
    }
    return switch ((request.status, request.kind)) {
      (.requested, _) => [
        button('approve', l10n.returnApprove, () => _approve(request.id), primary: true),
        button('reject', l10n.returnReject, () => _reject(request.id)),
      ],
      (.shippedBack, _) => [
        button(
          'receive',
          l10n.returnMarkReceived,
          () => ref.read(returnActionsProvider.notifier).receive(request.id),
          primary: true,
        ),
      ],
      (.received, .exchange) => [
        button(
          'replacement',
          l10n.returnShipReplacement,
          () => _shipReplacement(request.id),
          primary: true,
        ),
      ],
      _ when request.canRestock => [
        button('restock', l10n.returnRestock, () => _restock(request.id)),
      ],
      _ => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.seller ? sellerReturnsProvider(queue) : null;
    final page = provider == null ? ref.watch(customerReturnsProvider) : ref.watch(provider);
    final busy = ref.watch(returnActionsProvider.select((state) => state.runningId != null));
    final moneyLocale = ref.watch(moneyLocaleProvider);
    ref.listen(returnActionsProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(context, friendlyError(next.error ?? l10n.returnUpdatedMessage, l10n));
      }
      if (next.doneSerial != (previous?.doneSerial ?? 0)) {
        messenger.show(context, l10n.returnUpdatedMessage);
      }
    });
    void reload() => provider == null
        ? ref.invalidate(customerReturnsProvider)
        : ref.invalidate(sellerReturnsProvider);
    Future<void> loadMore() => provider == null
        ? ref.read(customerReturnsProvider.notifier).loadMore()
        : ref.read(provider.notifier).loadMore();

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(widget.seller ? l10n.shopReturnsTitle : l10n.returnsTitle),
      ),
      body: ResponsiveCenter(
        child: Column(
          children: [
            if (widget.seller)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpace.md,
                  top: AppSpace.sm,
                  right: AppSpace.md,
                ),
                child: SegmentedButton<ReturnQueue>(
                  segments: [
                    ButtonSegment(value: ReturnQueue.open, label: Text(l10n.returnShowWaiting)),
                    ButtonSegment(value: ReturnQueue.all, label: Text(l10n.returnShowAll)),
                  ],
                  selected: {queue},
                  onSelectionChanged: (selection) =>
                      setState(() => queue = selection.firstOrNull ?? queue),
                ),
              ),
            Expanded(
              child: page.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    AppErrorState(message: friendlyError(error, l10n), onRetry: reload),
                data: (list) {
                  if (list.items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.assignment_return_outlined,
                      title: l10n.returnsEmptyTitle,
                      message: widget.seller ? l10n.shopReturnsEmptyBody : l10n.returnsEmptyBody,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpace.md),
                      itemCount: list.items.length + 1,
                      separatorBuilder: (_, _) => AppSpace.gapSm,
                      itemBuilder: (_, index) {
                        if (index == list.items.length) {
                          return AppLoadMoreFooter(
                            hasMore: list.hasMore,
                            loading: list.loadingMore,
                            failed: list.loadMoreFailed,
                            onLoadMore: loadMore,
                          );
                        }
                        final request = list.items[index];
                        final shortId = request.orderId.length > 8
                            ? request.orderId.substring(request.orderId.length - 8)
                            : request.orderId;
                        return ReturnCard(
                          key: AppWidgetKeys.returnCard(request.id),
                          title: l10n.joinedFacts(
                            l10n.returnOrderShort(shortId),
                            (request.orderTotalSatang / 100).asCurrency(moneyLocale),
                          ),
                          subtitle: l10n.joinedFacts(
                            returnKindLabel(l10n, request.kind),
                            returnReasonLabel(l10n, request.reason),
                          ),
                          status: returnStatusLabel(l10n, request.status),
                          open: request.status.isOpen,
                          details: [
                            widget.seller
                                ? l10n.returnFromCustomer(request.customerName)
                                : request.shopName,
                            if (request.partial && request.items.isNotEmpty)
                              l10n.returnPartOfOrder(
                                request.items.map((item) => item.label).join(', '),
                              ),
                            if (request.kind == .refund && request.refundSatang > 0)
                              l10n.returnRefundAmount(
                                (request.refundSatang / 100).asCurrency(moneyLocale),
                              ),
                            if (request.note.isNotEmpty) request.note,
                            if (request.sellerNote.isNotEmpty)
                              l10n.returnShopNote(request.sellerNote),
                            if (request.returnTracking.isNotEmpty)
                              '${request.returnCarrier} ${request.returnTracking}',
                            if (request.replacementTracking.isNotEmpty)
                              '${request.replacementCarrier} ${request.replacementTracking}',
                            if (request.restockedAt != null) l10n.returnRestockedNote,
                          ],
                          photos: request.photos,
                          actions: [
                            for (final step in _steps(request, busy))
                              ReturnActionButton(
                                key: AppWidgetKeys.returnAction(request.id, step.action),
                                step: step,
                              ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A step the viewer can take on a return; [primary] when it is the expected
/// next one. Without [onPressed] another step is still running.
class ReturnStep {
  const ReturnStep({
    required this.action,
    required this.label,
    required this.onPressed,
    required this.primary,
  });

  final String action;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
}

class ReturnActionButton extends StatelessWidget {
  const ReturnActionButton({super.key, required this.step});

  final ReturnStep step;

  @override
  Widget build(BuildContext context) => step.primary
      ? FilledButton(onPressed: step.onPressed, child: Text(step.label))
      : OutlinedButton(onPressed: step.onPressed, child: Text(step.label));
}
