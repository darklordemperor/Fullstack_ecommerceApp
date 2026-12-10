import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

/// Gently pulses its placeholder child while content loads, as one
/// "Loading" element for screen readers. With reduced motion it stays still.
class AppSkeletonPulse extends StatefulWidget {
  const AppSkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<AppSkeletonPulse> createState() => _AppSkeletonPulseState();
}

class _AppSkeletonPulseState extends State<AppSkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loadingContent,
      container: true,
      child: ExcludeSemantics(
        child: FadeTransition(opacity: _controller, child: widget.child),
      ),
    );
  }
}

/// A rounded placeholder block in the surface's muted tone.
class AppSkeletonBox extends StatelessWidget {
  const AppSkeletonBox({super.key, this.width, required this.height, this.circle = false});

  final double? width;
  final double height;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: circle ? null : AppRadius.brSm,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
      ),
    );
  }
}

/// Placeholder rows shaped like the cards of a list (orders, cart lines,
/// notifications, seller products).
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return AppSkeletonPulse(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: rows,
        separatorBuilder: (context, index) => AppSpace.gapMd,
        itemBuilder: (context, index) => const AppSkeletonRow(),
      ),
    );
  }
}

/// One card-shaped placeholder row: a thumbnail and three text lines.
class AppSkeletonRow extends StatelessWidget {
  const AppSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            AppSkeletonBox(width: 64, height: 64),
            AppSpace.gapMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeletonBox(height: 14),
                  AppSpace.gapSm,
                  FractionallySizedBox(
                    widthFactor: .6,
                    child: AppSkeletonBox(height: 12),
                  ),
                  AppSpace.gapSm,
                  FractionallySizedBox(
                    widthFactor: .35,
                    child: AppSkeletonBox(height: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder product cards in the two-column catalog grid.
class AppSkeletonProductGrid extends StatelessWidget {
  const AppSkeletonProductGrid({super.key, this.cards = 6});

  final int cards;

  @override
  Widget build(BuildContext context) {
    return AppSkeletonPulse(
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: AppSpace.md,
          crossAxisSpacing: AppSpace.md,
          childAspectRatio: .62,
        ),
        itemCount: cards,
        itemBuilder: (context, index) => const AppSkeletonProductCard(),
      ),
    );
  }
}

/// One product-card placeholder: image area, two name lines and a price.
class AppSkeletonProductCard extends StatelessWidget {
  const AppSkeletonProductCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: AppSkeletonBox(height: double.infinity)),
          Padding(
            padding: EdgeInsets.all(AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSkeletonBox(height: 14),
                AppSpace.gapSm,
                FractionallySizedBox(
                  widthFactor: .7,
                  child: AppSkeletonBox(height: 14),
                ),
                AppSpace.gapMd,
                FractionallySizedBox(
                  widthFactor: .45,
                  child: AppSkeletonBox(height: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A product or order page placeholder: a large image, title lines and chips.
class AppSkeletonDetail extends StatelessWidget {
  const AppSkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonPulse(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        children: const [
          AspectRatio(aspectRatio: 4 / 3, child: AppSkeletonBox(height: double.infinity)),
          AppSpace.gapLg,
          AppSkeletonBox(height: 22),
          AppSpace.gapSm,
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: .5,
            child: AppSkeletonBox(height: 22),
          ),
          AppSpace.gapLg,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              AppSkeletonBox(width: 110, height: 32),
              AppSkeletonBox(width: 80, height: 32),
              AppSkeletonBox(width: 96, height: 32),
            ],
          ),
          AppSpace.gapLg,
          AppSkeletonBox(height: 96),
        ],
      ),
    );
  }
}
