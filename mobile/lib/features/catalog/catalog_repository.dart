import '../../core/api/api_client.dart';
import 'catalog_models.dart';

class CatalogRepository {
  CatalogRepository(this._api);

  final ApiClient _api;

  Future<List<Country>> getCountries() async {
    final response = await _api.get('catalog/countries') as List<dynamic>;
    return response
        .map((item) => Country.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<Category>> getCategories({String? countryCode}) async {
    final response =
        await _api.get('catalog/categories', query: {'country': countryCode})
            as List<dynamic>;
    return response
        .map((item) => Category.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<Channel>> getChannels({
    String? countryCode,
    bool freeOnly = false,
  }) async {
    const pageSize = 100;
    final channels = <Channel>[];
    var offset = 0;
    while (true) {
      final response =
          await _api.get(
                'catalog/channels',
                query: {
                  'country': countryCode,
                  'free_only': freeOnly ? 'true' : null,
                  'limit': '$pageSize',
                  'offset': '$offset',
                },
              )
              as List<dynamic>;
      channels.addAll(
        response.map((item) => Channel.fromJson(item as Map<String, dynamic>)),
      );
      if (response.length < pageSize) break;
      offset += pageSize;
    }
    return channels;
  }

  Future<List<Program>> getPrograms({String? countryCode}) async {
    final response = await _api.get(
          'catalog/programs',
          query: {'country': countryCode},
        )
        as List<dynamic>;
    return response
        .map((item) => Program.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
