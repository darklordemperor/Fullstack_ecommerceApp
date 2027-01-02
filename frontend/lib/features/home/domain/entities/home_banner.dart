/// What tapping a banner opens.
enum HomeBannerLink { none, product, shop, category }

/// A notice of the marketplace at the top of the home page.
class HomeBanner {
  const HomeBanner({
    this.id = '',
    required this.titleEn,
    required this.titleTh,
    this.textEn = '',
    this.textTh = '',
    this.image = '',
    this.link = .none,
    this.linkValue = '',
  });

  factory HomeBanner.fromJson(Map<String, dynamic> json) => HomeBanner(
    id: json['id'] as String? ?? '',
    titleEn: json['title_en'] as String? ?? '',
    titleTh: json['title_th'] as String? ?? '',
    textEn: json['text_en'] as String? ?? '',
    textTh: json['text_th'] as String? ?? '',
    image: json['image'] as String? ?? '',
    // A kind this version does not know opens nothing.
    link: HomeBannerLink.values.asNameMap()[json['link_type']] ?? .none,
    linkValue: json['link_value'] as String? ?? '',
  );

  /// What its totals are counted under.
  final String id;
  final String titleEn;
  final String titleTh;
  final String textEn;
  final String textTh;
  final String image;
  final HomeBannerLink link;

  /// The id of the product or shop, or the category's code.
  final String linkValue;

  String title(String languageCode) => languageCode == 'th' ? titleTh : titleEn;

  /// The longer text, empty when this language has none.
  String text(String languageCode) => languageCode == 'th' ? textTh : textEn;
}
