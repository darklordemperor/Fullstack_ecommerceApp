import 'package:material_ui/material_ui.dart';

/// A scrolling page with a few fixed widgets around a list of rows. Rows are
/// only built when they come near the screen, however many there are.
class AppSectionedList extends StatelessWidget {
  const AppSectionedList({
    required this.padding,
    required this.itemCount,
    required this.itemBuilder,
    this.leading = const [],
    this.trailing = const [],
    this.controller,
    this.physics,
    super.key,
  });

  final EdgeInsetsGeometry padding;

  /// Shown before the rows.
  final List<Widget> leading;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Shown after the rows.
  final List<Widget> trailing;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      physics: physics,
      slivers: [
        SliverPadding(
          padding: padding,
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverList.list(children: leading),
              SliverList.builder(itemCount: itemCount, itemBuilder: itemBuilder),
              SliverList.list(children: trailing),
            ],
          ),
        ),
      ],
    );
  }
}
