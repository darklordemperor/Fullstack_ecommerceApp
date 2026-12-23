import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/search_option.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/search_suggestion_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The catalog search. An empty field offers the recent searches; typed text
/// is completed with categories, products and shops.
class CatalogSearchField extends ConsumerStatefulWidget {
  const CatalogSearchField({required this.categories, super.key});

  /// API values of the categories to match.
  final List<String> categories;

  @override
  ConsumerState<CatalogSearchField> createState() => _CatalogSearchFieldState();
}

class _CatalogSearchFieldState extends ConsumerState<CatalogSearchField> {
  static const _pauseBeforeAsking = Duration(milliseconds: 300);
  static const _shortestText = 2;

  late final _text = TextEditingController(text: ref.read(searchProvider));
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_offerRecentSearches);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_offerRecentSearches)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  /// The options are only asked for when the text changes, so opening an empty
  /// field changes its selection-free text back and forth once.
  void _offerRecentSearches() {
    if (!_focus.hasFocus || _text.text.isNotEmpty) return;
    _text
      ..text = ' '
      ..clear();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the list loaded for the moment the field opens.
    ref.watch(recentSearchesProvider);
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<SearchOption>(
        textEditingController: _text,
        focusNode: _focus,
        displayStringForOption: (option) => switch (option) {
          RecentSearchOption(:final text) => text,
          CategoryOption() => '',
          ProductOption() || ShopOption() => _text.text,
        },
        optionsBuilder: (value) => _options(value.text.trim()),
        onSelected: _open,
        fieldViewBuilder: (context, controller, focusNode, _) => ListenableBuilder(
          listenable: controller,
          builder: (context, _) => TextField(
            key: AppWidgetKeys.catalogSearchField,
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.l10n.clearSearch,
                      onPressed: _clear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              hintText: context.l10n.searchProducts,
              filled: true,
            ),
            textInputAction: .search,
            // Enter searches the typed text, never the highlighted option.
            onSubmitted: (value) async => _search(value.trim()),
          ),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: AlignmentDirectional.topStart,
          child: Material(
            elevation: 6,
            clipBehavior: .antiAlias,
            borderRadius: const .all(.circular(16)),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth, maxHeight: 360),
              child: SingleChildScrollView(
                child: ListBody(
                  children: [
                    for (final option in options)
                      SearchOptionTile(option: option, onTap: () => onSelected(option)),
                    if (options.firstOrNull is RecentSearchOption)
                      TextButton(
                        onPressed: () async {
                          _focus.unfocus();
                          await ref.read(recentSearchesProvider.notifier).clear();
                        },
                        child: Text(context.l10n.clearRecentSearches),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<List<SearchOption>> _options(String text) async {
    final context = this.context;
    if (text.isEmpty) {
      return [
        for (final search in ref.read(recentSearchesProvider).value ?? const <String>[])
          RecentSearchOption(search),
      ];
    }
    final categories = [
      for (final category in widget.categories)
        if (_categoryMatches(category, text.toLowerCase())) CategoryOption(category),
    ];
    if (text.length < _shortestText) return categories;
    // Only the text left after a pause is worth a request.
    await Future<void>.delayed(_pauseBeforeAsking);
    if (!context.mounted || _text.text.trim() != text) return const [];
    try {
      return [...categories, ...await ref.read(searchSuggestionRepositoryProvider).suggest(text)];
    } catch (_) {
      // Suggestions are a help, not a need: searching still works.
      return categories;
    }
  }

  /// Compares with the category's name in every language of the app.
  bool _categoryMatches(String category, String text) => AppLocalizations.supportedLocales.any(
    (locale) => lookupAppLocalizations(locale).categoryName(category).toLowerCase().contains(text),
  );

  Future<void> _open(SearchOption option) async {
    switch (option) {
      case RecentSearchOption(:final text):
        await _search(text);
      case CategoryOption(:final category):
        _focus.unfocus();
        ref.read(searchProvider.notifier).set('');
        ref.read(categoryProvider.notifier).set(category);
        ref.read(productPageProvider.notifier).set(1);
      case ProductOption(:final id):
        _focus.unfocus();
        await ProductDetailRoute(id: id).push<void>(context);
      case ShopOption(:final sellerId):
        _focus.unfocus();
        await SellerProfileRoute(seller: sellerId).push<void>(context);
    }
  }

  Future<void> _search(String text) async {
    _focus.unfocus();
    ref.read(searchProvider.notifier).set(text);
    ref.read(productPageProvider.notifier).set(1);
    await ref.read(recentSearchesProvider.notifier).add(text);
  }

  void _clear() {
    _text.clear();
    if (ref.read(searchProvider).isEmpty) return;
    ref.read(searchProvider.notifier).set('');
    ref.read(productPageProvider.notifier).set(1);
  }
}

/// One suggestion, with an icon that says what it opens.
class SearchOptionTile extends StatelessWidget {
  const SearchOptionTile({required this.option, required this.onTap, super.key});

  final SearchOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, title, kind) = switch (option) {
      RecentSearchOption(:final text) => (Icons.history_rounded, text, null),
      CategoryOption(:final category) => (
        Icons.category_outlined,
        categoryLabel(context, category),
        l10n.searchKindCategory,
      ),
      ProductOption(:final name) => (Icons.search_rounded, name, null),
      ShopOption(:final shopName) => (Icons.storefront_outlined, shopName, l10n.searchKindShop),
    };
    return ListTile(
      leading: Icon(icon),
      title: Text(title, maxLines: 2, overflow: .ellipsis),
      subtitle: kind == null ? null : Text(kind),
      onTap: onTap,
    );
  }
}
