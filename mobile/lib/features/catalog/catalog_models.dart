class Country {
  const Country({
    required this.id,
    required this.name,
    required this.code,
    this.flagUrl,
  });

  final String id;
  final String name;
  final String code;
  final String? flagUrl;

  factory Country.fromJson(Map<String, dynamic> json) => Country(
    id: json['id'] as String,
    name: json['name'] as String,
    code: json['code'] as String,
    flagUrl: json['flag_url'] as String?,
  );
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.iconUrl,
  });

  final String id;
  final String name;
  final String slug;
  final String? iconUrl;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
    iconUrl: json['icon_url'] as String?,
  );
}

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.slug,
    required this.country,
    required this.categories,
    required this.isFree,
    this.logoUrl,
    this.bannerUrls = const [],
    this.bannerDescriptions = const [],
    this.description,
  });

  final String id;
  final String name;
  final String slug;
  final Country country;
  final List<Category> categories;
  final bool isFree;
  final String? logoUrl;
  final List<String> bannerUrls;
  final List<String> bannerDescriptions;
  final String? description;

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
    country: Country.fromJson(json['country'] as Map<String, dynamic>),
    categories: (json['categories'] as List<dynamic>? ?? const [])
        .map((item) => Category.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    isFree: json['is_free'] as bool? ?? false,
    logoUrl: json['logo_url'] as String?,
    bannerUrls: (json['banner_urls'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(growable: false),
    bannerDescriptions:
        (json['banner_descriptions'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(growable: false),
    description: json['description'] as String?,
  );
}

class Program {
  const Program({
    required this.id,
    required this.channelId,
    required this.title,
    required this.description,
    required this.presentationImageUrl,
    required this.bannerImageUrl,
    required this.schedules,
    required this.channelName,
    this.channelLogoUrl,
  });

  final String id;
  final String channelId;
  final String title;
  final String description;
  final String presentationImageUrl;
  final String bannerImageUrl;
  final List<String> schedules;
  final String channelName;
  final String? channelLogoUrl;

  factory Program.fromJson(Map<String, dynamic> json) {
    final channel = json['channel'] as Map<String, dynamic>;
    return Program(
      id: json['id'] as String,
      channelId: json['channel_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      presentationImageUrl: json['presentation_image_url'] as String,
      bannerImageUrl: json['banner_image_url'] as String,
      schedules: (json['schedules'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      channelName: channel['name'] as String? ?? '',
      channelLogoUrl: channel['logo_url'] as String?,
    );
  }
}
