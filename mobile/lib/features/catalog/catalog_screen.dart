import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:country_picker/country_picker.dart' as phone_picker;

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_header.dart';
import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_skeleton.dart';
import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_palette.dart';
import '../../core/ui/tvchap_see_all_button.dart';
import '../player/player_screen.dart';
import 'catalog_models.dart';
import 'catalog_repository.dart';
import 'hero_mirror_carousel.dart';
import '../profile/profile_screen.dart';
import '../auth/auth_state.dart';

Color get _navy => TvChapPalette.text;
Color get _blue => TvChapPalette.primary;
Color get _page => TvChapPalette.background;
Color get _line => TvChapPalette.outline;
Color get _muted => TvChapPalette.muted;

class _CompactChannelCard extends StatefulWidget {
  const _CompactChannelCard({
    required this.channel,
    required this.resolveMediaUrl,
    required this.onTap,
  });

  final Channel channel;
  final String Function(String) resolveMediaUrl;
  final VoidCallback onTap;

  @override
  State<_CompactChannelCard> createState() => _CompactChannelCardState();
}

class _CompactChannelCardState extends State<_CompactChannelCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final logoPath = widget.channel.logoUrl?.trim();
    final logoUrl = logoPath == null || logoPath.isEmpty
        ? null
        : widget.resolveMediaUrl(logoPath);
    final badgeColor = widget.channel.isFree
        ? const Color(0xFF248247)
        : const Color(0xFFD43B42);
    final cardWidth = ((MediaQuery.sizeOf(context).width - 32 - 24) / 3.5)
        .clamp(78.0, 120.0)
        .toDouble();

    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (focused) {
        if (_focused != focused) setState(() => _focused = focused);
      },
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: cardWidth,
        height: 98,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: cardWidth - 4,
                  height: 52,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: TvChapPalette.surfaceRaised,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _focused ? _blue : _line,
                      width: _focused ? 1.5 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: logoUrl == null
                      ? Text(
                          widget.channel.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _navy,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Image.network(
                          logoUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Text(
                            widget.channel.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _navy,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    child: Text(
                      widget.channel.isFree ? 'Gratuite' : 'Payante',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              widget.channel.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 10,
                height: 1.05,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.preferredPhoneCountryIso,
    this.phoneNumber,
    this.openSubscriptionsOnStart = false,
  });

  final String? preferredPhoneCountryIso;
  final String? phoneNumber;
  final bool openSubscriptionsOnStart;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _api = ApiClient();
  late final _repository = CatalogRepository(_api);
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _countrySearchController = TextEditingController();
  final _countrySearchFocusNode = FocusNode();

  List<Country> _countries = const [];
  List<Category> _categories = const [];
  List<Channel> _channels = const [];
  List<Channel> _freeChannels = const [];
  List<Program> _programs = const [];
  final Set<String> _favoriteChannelIds = <String>{};
  List<Channel> _favoriteChannels = const [];
  List<Map<String, dynamic>> _watchHistory = const [];
  bool _personalDataLoading = false;
  String? _personalDataError;
  String? _countryCode;
  String? _categorySlug;
  String _search = '';
  String _channelFilter = 'Toutes';
  String? _error;
  bool _loading = true;
  bool _showRecommendations = false;
  bool _showFreeChannels = false;
  String? _focusedChannelGridId;
  bool _searchOverlayVisible = false;
  bool _countryOverlayVisible = false;
  bool _hideBottomNavigation = false;
  String _countrySearch = '';
  int _selectedTab = 0;
  int _subscriptionsRequest = 0;
  int _requestNumber = 0;

  @override
  void initState() {
    super.initState();
    if (widget.openSubscriptionsOnStart) {
      _selectedTab = 4;
      _subscriptionsRequest = 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    });
    _loadCatalog();
    _loadPersonalCatalogData();
  }

  Future<void> _loadPersonalCatalogData() async {
    final token = AuthState.instance.accessToken;
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _favoriteChannels = const [];
          _watchHistory = const [];
          _favoriteChannelIds.clear();
        });
      }
      return;
    }
    setState(() {
      _personalDataLoading = true;
      _personalDataError = null;
    });
    try {
      final results = await Future.wait([
        _api.get('users/me/favorites', bearerToken: token),
        _api.get(
          'users/me/history',
          query: const {'limit': '100'},
          bearerToken: token,
        ),
      ]);
      final favorites = (results[0] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(Channel.fromJson)
          .toList(growable: false);
      final history = (results[1] as List<dynamic>)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _favoriteChannels = favorites;
        _favoriteChannelIds
          ..clear()
          ..addAll(favorites.map((channel) => channel.id));
        _watchHistory = history;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _personalDataError = error.message);
    } on Object {
      if (mounted) {
        setState(
          () => _personalDataError =
              'Vos données personnelles n’ont pas pu être chargées.',
        );
      }
    } finally {
      if (mounted) setState(() => _personalDataLoading = false);
    }
  }

  Future<bool> _setFavorite(Channel channel, bool isFavorite) async {
    final token = AuthState.instance.accessToken;
    if (token == null || token.isEmpty) {
      _showMessage('Connectez-vous pour gérer vos favoris.');
      return false;
    }
    try {
      if (isFavorite) {
        await _api.put(
          'users/me/favorites/${channel.id}',
          body: const {},
          bearerToken: token,
        );
      } else {
        await _api.delete(
          'users/me/favorites/${channel.id}',
          bearerToken: token,
        );
      }
      if (!mounted) return false;
      setState(() {
        if (isFavorite) {
          _favoriteChannelIds.add(channel.id);
          _favoriteChannels = [
            channel,
            ..._favoriteChannels.where((item) => item.id != channel.id),
          ];
        } else {
          _favoriteChannelIds.remove(channel.id);
          _favoriteChannels = _favoriteChannels
              .where((item) => item.id != channel.id)
              .toList(growable: false);
        }
      });
      _showMessage(
        isFavorite
            ? 'Chaîne ajoutée aux favoris.'
            : 'Chaîne retirée des favoris.',
      );
      return true;
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
      return false;
    } on Object {
      if (mounted) _showMessage('La mise à jour des favoris a échoué.');
      return false;
    }
  }

  Future<void> _clearWatchHistory() async {
    final token = AuthState.instance.accessToken;
    if (token == null) return;
    try {
      await _api.delete('users/me/history', bearerToken: token);
      if (!mounted) return;
      setState(() => _watchHistory = const []);
      _showMessage('Votre historique a été effacé.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) _showMessage('Impossible d’effacer l’historique.');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _countrySearchController.dispose();
    _countrySearchFocusNode.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _loadCatalog({bool loadCountries = false}) async {
    final requestNumber = ++_requestNumber;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final countries = loadCountries || _countries.isEmpty
          ? await _repository.getCountries()
          : _countries;
      final categories = await _repository.getCategories();
      final channels = await _repository.getChannels();
      final preferredCountry = _firstOrNull(
        countries.where((country) => country.code == 'CI'),
      );
      final currentlySelectedCountry = _firstOrNull(
        countries.where((country) => country.code == _countryCode),
      );
      final phoneCountryIso = _phoneCountryIso(countries);
      final accountCountry = _firstOrNull(
        countries.where((country) => country.code == phoneCountryIso),
      );
      final selectedCountry =
          currentlySelectedCountry?.code ??
          accountCountry?.code ??
          preferredCountry?.code ??
          (countries.isEmpty ? null : countries.first.code);
      final freeChannels = await _repository.getChannels(
        countryCode: selectedCountry,
        freeOnly: true,
      );
      final programs = await _repository.getPrograms(
        countryCode: selectedCountry,
      );
      if (!mounted || requestNumber != _requestNumber) return;
      setState(() {
        _countries = countries;
        _categories = categories;
        _channels = channels;
        _freeChannels = freeChannels;
        _programs = programs;
        _countryCode = selectedCountry;
        if (!_categories.any((category) => category.slug == _categorySlug)) {
          _categorySlug = null;
        }
      });
    } on ApiException catch (error) {
      if (!mounted || requestNumber != _requestNumber) return;
      setState(() => _error = error.message);
    } on Object {
      if (!mounted || requestNumber != _requestNumber) return;
      setState(
        () => _error = 'Le catalogue n’a pas pu être chargé. Réessayez.',
      );
    } finally {
      if (mounted && requestNumber == _requestNumber) {
        setState(() => _loading = false);
      }
    }
  }

  Country? get _selectedCountry =>
      _firstOrNull(_countries.where((country) => country.code == _countryCode));

  void _openGlobalSearch() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    _countrySearchController.clear();
    setState(() {
      _search = '';
      _countrySearch = '';
      _countryOverlayVisible = false;
      _searchOverlayVisible = true;
    });
  }

  void _closeGlobalSearch() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() {
      _search = '';
      _searchOverlayVisible = false;
    });
  }

  void _openCountrySelection() {
    FocusScope.of(context).unfocus();
    _countrySearchController.clear();
    setState(() {
      _countrySearch = '';
      _searchOverlayVisible = false;
      _countryOverlayVisible = true;
    });
  }

  void _closeCountrySelection() {
    FocusScope.of(context).unfocus();
    _countrySearchController.clear();
    setState(() {
      _countrySearch = '';
      _countryOverlayVisible = false;
    });
  }

  void _selectCountry(Country country) {
    FocusScope.of(context).unfocus();
    _countrySearchController.clear();
    setState(() {
      _countryCode = country.code;
      _categorySlug = null;
      _countrySearch = '';
      _countryOverlayVisible = false;
    });
    _loadCatalog();
  }

  List<Country> get _filteredCountryOptions {
    final query = _countrySearch.trim().toLowerCase();
    if (query.isEmpty) return _countries;
    return _countries
        .where(
          (country) =>
              country.name.toLowerCase().contains(query) ||
              country.code.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  List<Channel> get _globalSearchResults {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return const [];
    return _channels
        .where((channel) {
          final searchable = <String>[
            channel.name,
            channel.slug,
            channel.country.name,
            channel.country.code,
            ...channel.categories.expand(
              (category) => [category.name, category.slug],
            ),
          ];
          return searchable.any((value) => value.toLowerCase().contains(query));
        })
        .toList(growable: false);
  }

  String? _phoneCountryIso(List<Country> activeCountries) {
    final requestedIso = widget.preferredPhoneCountryIso?.toUpperCase();
    if (requestedIso != null &&
        activeCountries.any((country) => country.code == requestedIso)) {
      return requestedIso;
    }

    final phoneDigits = widget.phoneNumber?.replaceAll(RegExp(r'\D'), '');
    if (phoneDigits == null || phoneDigits.isEmpty) return null;
    final activeCountryCodes = activeCountries
        .map((country) => country.code.toUpperCase())
        .toSet();
    final matchingCallingCodes =
        phone_picker.CountryService()
            .getAll()
            .where(
              (country) =>
                  activeCountryCodes.contains(country.countryCode) &&
                  country.phoneCode.isNotEmpty &&
                  phoneDigits.startsWith(country.phoneCode),
            )
            .toList()
          ..sort((a, b) => b.phoneCode.length.compareTo(a.phoneCode.length));
    return matchingCallingCodes.isEmpty
        ? null
        : matchingCallingCodes.first.countryCode;
  }

  List<Channel> get _countryChannels => _channels
      .where((channel) => channel.country.code == _countryCode)
      .toList(growable: false);

  List<HeroSlideData> get _heroSlides {
    final slides = <HeroSlideData>[];
    for (final channel in _freeChannels) {
      // Use the three banner slots of each free channel. Empty image slots
      // are skipped so they never become blank carousel pages.
      final bannerCount = channel.bannerUrls.length < 3
          ? channel.bannerUrls.length
          : 3;
      for (var index = 0; index < bannerCount; index++) {
        final bannerUrl = channel.bannerUrls[index].trim();
        if (bannerUrl.isEmpty) continue;
        final rawDescription = index < channel.bannerDescriptions.length
            ? channel.bannerDescriptions[index].trim()
            : '';
        if (rawDescription.isEmpty) continue;
        slides.add((
          channel: channel,
          bannerUrl: bannerUrl,
          logoUrl: null,
          bannerDescription: rawDescription.isEmpty ? null : rawDescription,
        ));
      }
    }
    return slides;
  }

  List<HeroSlideData> get _recommendationSlides {
    final slides = <HeroSlideData>[];
    for (final channel in _recommendedChannels) {
      final bannerCount = channel.bannerUrls.length < 3
          ? channel.bannerUrls.length
          : 3;
      var addedBanner = false;
      for (var index = 0; index < bannerCount; index++) {
        final bannerUrl = channel.bannerUrls[index].trim();
        final description = index < channel.bannerDescriptions.length
            ? channel.bannerDescriptions[index].trim()
            : '';
        if (bannerUrl.isEmpty || description.isEmpty) continue;
        slides.add((
          channel: channel,
          bannerUrl: bannerUrl,
          logoUrl: null,
          bannerDescription: description,
        ));
        addedBanner = true;
      }
      if (!addedBanner && channel.logoUrl?.trim().isNotEmpty == true) {
        slides.add((
          channel: channel,
          bannerUrl: null,
          logoUrl: channel.logoUrl,
          bannerDescription: null,
        ));
      }
    }
    return slides;
  }

  List<Channel> get _searchedChannels {
    final query = _search.trim().toLowerCase();
    return _channels
        .where((channel) {
          final matchesQuery =
              query.isEmpty ||
              channel.name.toLowerCase().contains(query) ||
              channel.country.name.toLowerCase().contains(query) ||
              channel.categories.any(
                (category) => category.name.toLowerCase().contains(query),
              );
          final matchesCategory =
              _categorySlug == null ||
              channel.categories.any(
                (category) => category.slug == _categorySlug,
              );
          final matchesFilter = switch (_channelFilter) {
            'Gratuites' => channel.isFree,
            'Payantes' => !channel.isFree,
            'Sports' => _channelMatches(channel, const ['sport']),
            'Films' => _channelMatches(channel, const [
              'film',
              'cinema',
              'cinéma',
              'movie',
              'serie',
              'série',
            ]),
            _ => true,
          };
          return matchesQuery && matchesCategory && matchesFilter;
        })
        .toList(growable: false);
  }

  bool _channelMatches(Channel channel, List<String> words) {
    final values = <String>[
      channel.name,
      channel.slug,
      ...channel.categories.expand(
        (category) => [category.name, category.slug],
      ),
    ].map((value) => value.toLowerCase());
    return values.any((value) => words.any(value.contains));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: tvchapPrimary,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: tvchapPrimary,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: PopScope(
      canPop:
          !_searchOverlayVisible &&
          !_countryOverlayVisible &&
          !_showRecommendations &&
          !_showFreeChannels,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchOverlayVisible) _closeGlobalSearch();
        if (!didPop && _countryOverlayVisible) _closeCountrySelection();
        if (!didPop && _showRecommendations) {
          setState(() => _showRecommendations = false);
        }
        if (!didPop && _showFreeChannels) {
          setState(() => _showFreeChannels = false);
        }
      },
      child: Scaffold(
        backgroundColor: _page,
        body: SafeArea(
          bottom: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IndexedStack(
                index: _selectedTab,
                children: [
                  _showRecommendations
                      ? _buildRecommendations()
                      : _showFreeChannels
                      ? _buildFreeChannelsPage()
                      : _buildHome(),
                  _buildAllChannels(),
                  _buildFavorites(),
                  _buildHistoryPage(),
                  ProfileScreen(
                    api: _api,
                    onOpenTab: (index) => setState(() => _selectedTab = index),
                    onOpenSearch: _openGlobalSearch,
                    onImmersiveSubpageChanged: (hidden) =>
                        setState(() => _hideBottomNavigation = hidden),
                    initialShowSubscriptions: widget.openSubscriptionsOnStart,
                    subscriptionsRequest: _subscriptionsRequest,
                  ),
                ],
              ),
              if (_searchOverlayVisible)
                Positioned.fill(child: _buildGlobalSearchOverlay()),
              if (_countryOverlayVisible)
                Positioned.fill(child: _buildCountrySelectionOverlay()),
            ],
          ),
        ),
        bottomNavigationBar:
            _searchOverlayVisible ||
                _countryOverlayVisible ||
                _hideBottomNavigation
            ? null
            : _buildBottomNavigation(),
      ),
    ),
  );

  Widget _buildBottomNavigation() {
    final surface = TvChapPalette.surface;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              _bottomItem(
                0,
                'Accueil',
                TvChapIcons.home,
                TvChapIcons.homeFilled,
              ),
              _bottomItem(
                1,
                'Les chaînes',
                TvChapIcons.liveTv,
                TvChapIcons.liveTv,
              ),
              _bottomItem(
                2,
                'Favoris',
                TvChapIcons.heart,
                TvChapIcons.heartFilled,
              ),
              _bottomItem(
                3,
                'Historique',
                TvChapIcons.history,
                TvChapIcons.history,
              ),
              _bottomItem(
                4,
                'Profil',
                TvChapIcons.user,
                TvChapIcons.userFilled,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomItem(
    int index,
    String label,
    TvChapIcons icon,
    TvChapIcons activeIcon,
  ) {
    final selected = _selectedTab == index;
    final activeColor = _blue;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _selectedTab = index;
          if (index == 0) _showRecommendations = false;
          if (index == 0) _showFreeChannels = false;
          if (index == 1) _categorySlug = null;
        }),
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TvChapIcon(
                selected ? activeIcon : icon,
                size: 21,
                color: selected ? activeColor : _navy,
              ),
              SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? activeColor : _navy,
                  fontSize: 9,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHome() {
    final freeChannels = _freeChannels;
    final featuredChannels = _heroSlides;
    return Column(
      children: [
        _mainTabHeader(null, showSearch: true, center: _countryPicker()),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadCatalog(loadCountries: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                SizedBox(height: 8),
                if (_error != null)
                  _buildError()
                else if (_loading && _channels.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 8, bottom: 20),
                    child: CatalogHomeSkeleton(),
                  )
                else ...[
                  if (featuredChannels.isNotEmpty)
                    HeroMirrorCarousel(
                      slides: featuredChannels,
                      resolveMediaUrl: _api.resolveMediaUrl,
                      onTapSlide: _showChannelDetails,
                    )
                  else
                    _emptyEventBanner(),
                  SizedBox(height: 22),
                  _freeChannelsHomeSection(freeChannels),
                  SizedBox(height: 22),
                  _sectionTitle(
                    'Les programmes',
                    onSeeAll: _programs.isEmpty ? null : _showAllPrograms,
                  ),
                  SizedBox(height: 10),
                  _programRail(_programs),
                  SizedBox(height: 22),
                  _sectionTitle(
                    'Recommandées pour vous',
                    onSeeAll: _openRecommendations,
                  ),
                  SizedBox(height: 16),
                  _recommendationPreview(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _mainTabHeader(
    String? title, {
    bool showSearch = false,
    Widget? center,
  }) => TvChapHeader(
    title: title,
    center: center,
    onNotifications: () =>
        _showMessage('Vous n’avez pas de nouvelle notification.'),
    onSearch: showSearch ? _openGlobalSearch : null,
  );

  Widget _countryPicker() => Semantics(
    button: true,
    label: 'Choisir un pays',
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openCountrySelection,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_selectedCountry != null)
                _countryFlag(_selectedCountry!, size: 18)
              else
                TvChapIcon(TvChapIcons.globe, color: _navy, size: 17),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  _selectedCountry?.name ??
                      (_countries.isEmpty ? 'Aucun pays actif' : 'Pays'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 3),
              TvChapIcon(TvChapIcons.chevronDown, color: _navy, size: 15),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildGlobalSearchOverlay() => ColoredBox(
    color: TvChapPalette.surface,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SizedBox(
            height: 52,
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: false,
              textAlignVertical: TextAlignVertical.center,
              onChanged: (value) => setState(() => _search = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher une émission, une vidéo…',
                prefixIcon: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: TvChapIcon(
                      TvChapIcons.search,
                      color: _muted,
                      size: 19,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Material(
                    color: TvChapPalette.outline,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Fermer la recherche',
                      onPressed: _closeGlobalSearch,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      icon: TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 15,
                      ),
                    ),
                  ),
                ),
                filled: true,
                fillColor: TvChapPalette.field,
                hintStyle: TextStyle(color: _muted, fontSize: 12),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide(color: _line),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _search.isEmpty
              ? const SizedBox.expand()
              : _globalSearchResults.isEmpty
              ? Center(
                  child: Text(
                    'Aucun résultat trouvé.',
                    style: TextStyle(color: _muted, fontSize: 14),
                  ),
                )
              : ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _globalSearchResults.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: _line),
                  itemBuilder: (context, index) =>
                      _channelTile(_globalSearchResults[index], compact: true),
                ),
        ),
      ],
    ),
  );

  Widget _buildCountrySelectionOverlay() => ColoredBox(
    color: TvChapPalette.surface,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SizedBox(
            height: 52,
            child: TextField(
              controller: _countrySearchController,
              focusNode: _countrySearchFocusNode,
              autofocus: false,
              textAlignVertical: TextAlignVertical.center,
              onChanged: (value) => setState(() => _countrySearch = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un pays…',
                prefixIcon: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: TvChapIcon(
                      TvChapIcons.globe,
                      color: _muted,
                      size: 19,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Material(
                    color: TvChapPalette.outline,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Fermer la sélection du pays',
                      onPressed: _closeCountrySelection,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      icon: TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 15,
                      ),
                    ),
                  ),
                ),
                filled: true,
                fillColor: TvChapPalette.field,
                hintStyle: TextStyle(color: _muted, fontSize: 12),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide(color: _line),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _filteredCountryOptions.isEmpty
              ? Center(
                  child: Text(
                    _countries.isEmpty
                        ? 'Aucun pays actif pour le moment.'
                        : 'Aucun pays trouvé.',
                    style: TextStyle(color: _muted, fontSize: 14),
                  ),
                )
              : ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredCountryOptions.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: _line),
                  itemBuilder: (context, index) {
                    final country = _filteredCountryOptions[index];
                    final selected = country.code == _countryCode;
                    return InkWell(
                      onTap: () => _selectCountry(country),
                      child: SizedBox(
                        height: 58,
                        child: Row(
                          children: [
                            _countryFlag(country, size: 22),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                country.name,
                                style: TextStyle(
                                  color: _navy,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (selected)
                              TvChapIcon(
                                TvChapIcons.check,
                                color: _blue,
                                size: 18,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    ),
  );

  Widget _emptyEventBanner() => Container(
    height: 218,
    decoration: BoxDecoration(
      color: TvChapPalette.surface,
      borderRadius: BorderRadius.circular(13),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            color: TvChapPalette.surfaceRaised,
            alignment: Alignment.center,
            child: TvChapIcon(TvChapIcons.liveTv, color: _blue, size: 58),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(1, 7, 1, 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Les directs TVChap',
                style: TextStyle(
                  color: _navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Les chaînes en direct apparaîtront ici.',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _sectionTitle(String title, {VoidCallback? onSeeAll}) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            color: _navy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -.35,
          ),
        ),
      ),
      if (onSeeAll != null)
        TvChapSeeAllButton(onPressed: onSeeAll, color: _blue),
    ],
  );

  Widget _freeChannelsHomeSection(List<Channel> channels) => Container(
    padding: const EdgeInsets.fromLTRB(0, 16, 0, 18),
    decoration: BoxDecoration(color: _page),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Chaînes gratuites',
                style: TextStyle(
                  color: _navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TvChapSeeAllButton(
              onPressed: _openFreeChannelsPage,
              color: _blue,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (channels.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _countries.isEmpty
                  ? 'Aucun pays actif. Configurez au moins une chaîne gratuite active, puis activez le pays dans le backoffice.'
                  : _error == null
                  ? 'Aucune chaîne gratuite active pour ${_selectedCountry?.name ?? 'ce pays'}. '
                        'Activez les chaînes gratuites dans le backoffice.'
                  : 'Les chaînes gratuites seront affichées dès que le catalogue sera accessible.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: channels.length < 6 ? channels.length : 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.28,
            ),
            itemBuilder: (context, index) => _channelGridCard(channels[index]),
          ),
      ],
    ),
  );

  Widget _channelGridCard(Channel channel, {bool showAccessBadge = false}) {
    final logoPath = channel.logoUrl?.trim();
    final logoUrl = logoPath == null || logoPath.isEmpty
        ? null
        : _api.resolveMediaUrl(logoPath);
    final focused = _focusedChannelGridId == channel.id;

    return InkWell(
      onTap: () => _showChannelDetails(channel),
      onFocusChange: (hasFocus) {
        if (hasFocus && _focusedChannelGridId != channel.id) {
          setState(() => _focusedChannelGridId = channel.id);
        } else if (!hasFocus && _focusedChannelGridId == channel.id) {
          setState(() => _focusedChannelGridId = null);
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: TvChapPalette.surfaceRaised,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: focused ? _blue : _line,
                  width: focused ? 1.5 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(
                    child: logoUrl == null
                        ? Text(
                            channel.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : Image.network(
                            logoUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Text(
                              channel.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _navy,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                  ),
                  if (showAccessBadge)
                    Positioned(
                      top: -8,
                      left: -8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: channel.isFree
                              ? const Color(0xFF248247)
                              : const Color(0xFFD43B42),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Text(
                          channel.isFree ? 'Gratuite' : 'Payante',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            channel.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _programRail(List<Program> programs) {
    if (programs.isEmpty) {
      return _emptyInline(
        'Les programmes de ${_selectedCountry?.name ?? 'ce pays'} apparaîtront ici.',
      );
    }
    return SizedBox(
      height: 240,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 10.0;
          const thirdCardPeek = 14.0;
          final cardWidth =
              (constraints.maxWidth - 2 * gap - thirdCardPeek) / 2;
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: programs.length,
            separatorBuilder: (_, _) => SizedBox(width: gap),
            itemBuilder: (context, index) =>
                _programCard(programs[index], width: cardWidth),
          );
        },
      ),
    );
  }

  void _showAllPrograms() {
    if (_programs.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .9,
          child: Container(
            decoration: BoxDecoration(
              color: TvChapPalette.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Les programmes',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fermer',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: TvChapIcon(
                          TvChapIcons.close,
                          color: _navy,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 44) / 2;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              mainAxisExtent: 240,
                            ),
                        itemCount: _programs.length,
                        itemBuilder: (context, index) {
                          final program = _programs[index];
                          final channel = _firstOrNull(
                            _channels.where(
                              (item) => item.id == program.channelId,
                            ),
                          );
                          return _programCard(
                            program,
                            width: cardWidth,
                            onTap: channel == null
                                ? null
                                : () {
                                    Navigator.pop(sheetContext);
                                    _showChannelDetails(channel);
                                  },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _programCard(
    Program program, {
    required double width,
    VoidCallback? onTap,
  }) {
    final linkedChannel = _firstOrNull(
      _channels.where((channel) => channel.id == program.channelId),
    );
    final logoUrl = program.channelLogoUrl?.trim() ?? '';
    return InkWell(
      onTap:
          onTap ??
          (linkedChannel == null
              ? null
              : () => _showChannelDetails(linkedChannel)),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: width,
        height: 240,
        decoration: BoxDecoration(
          color: TvChapPalette.surfaceRaised,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              _api.resolveMediaUrl(program.presentationImageUrl),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: TvChapPalette.surfaceRaised,
                alignment: Alignment.center,
                child: TvChapIcon(TvChapIcons.liveTv, color: _blue, size: 34),
              ),
            ),
            Positioned(
              left: 11,
              bottom: 19,
              child: Transform.rotate(
                angle: -.12,
                child: Container(
                  width: 52,
                  height: 40,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: TvChapPalette.surface,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x440C1B37),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: logoUrl.isEmpty
                      ? TvChapIcon(TvChapIcons.liveTv, color: _navy, size: 22)
                      : Image.network(
                          _api.resolveMediaUrl(logoUrl),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => TvChapIcon(
                            TvChapIcons.liveTv,
                            color: _navy,
                            size: 22,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendationPreview() {
    final picks = _recommendedChannels;
    if (picks.isEmpty) {
      return _emptyInline(
        'Les recommandations apparaîtront dès que des chaînes seront disponibles.',
      );
    }
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: picks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) => _recommendedChannelCard(picks[index]),
      ),
    );
  }

  Widget _recommendedChannelCard(Channel channel) => _CompactChannelCard(
    channel: channel,
    resolveMediaUrl: _api.resolveMediaUrl,
    onTap: () => _showChannelDetails(channel),
  );

  List<Channel> get _recommendedChannels {
    final sameCountry = _countryChannels;
    final ordered = <Channel>[
      ...sameCountry.where((channel) => channel.isFree),
      ...sameCountry.where((channel) => !channel.isFree),
      ..._channels.where((channel) => channel.country.code != _countryCode),
    ];
    final seenIds = <String>{};
    return ordered
        .where((channel) => seenIds.add(channel.id))
        .toList(growable: false);
  }

  Widget _buildAllChannels() {
    final channels = _searchedChannels;
    return Column(
      children: [
        _mainTabHeader('Toutes les chaînes', showSearch: true),
        _filterRail(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadCatalog(loadCountries: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (_error != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _buildError(),
                    ),
                  )
                else if (_loading && _channels.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: ChannelListSkeleton(),
                    ),
                  )
                else if (channels.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyCatalog(isFiltered: true),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 22),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.28,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _channelGridCard(
                              channels[index],
                              showAccessBadge: true,
                            ),
                        childCount: channels.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterRail() => Container(
    color: TvChapPalette.surface,
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['Toutes', 'Gratuites', 'Payantes', 'Sports', 'Films'].map((
          label,
        ) {
          final selected = _channelFilter == label;
          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              onSelected: (_) => setState(() => _channelFilter = label),
              showCheckmark: false,
              labelStyle: TextStyle(
                color: selected ? Colors.white : _navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              selectedColor: _blue,
              backgroundColor: TvChapPalette.surfaceRaised,
              side: BorderSide(color: selected ? _blue : Colors.transparent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
          );
        }).toList(),
      ),
    ),
  );

  Widget _buildRecommendations() {
    final slides = _recommendationSlides;
    final recommendations = _recommendedChannels;
    return Column(
      children: [
        _catalogSubpageHeader(
          'Recommandations',
          onBack: () => setState(() => _showRecommendations = false),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadCatalog(loadCountries: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (_error != null)
                  _buildError()
                else if (_loading && _channels.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: RecommendationSkeleton(),
                  )
                else ...[
                  _sectionTitle('★  Recommandées pour vous'),
                  SizedBox(height: 16),
                  if (slides.isNotEmpty)
                    HeroMirrorCarousel(
                      slides: slides,
                      resolveMediaUrl: _api.resolveMediaUrl,
                      onTapSlide: _showChannelDetails,
                    )
                  else
                    _emptyInline(
                      'Les recommandations apparaîtront lorsque des chaînes seront actives.',
                    ),
                  SizedBox(height: 20),
                  _sectionTitle('Toutes les recommandations'),
                  SizedBox(height: 10),
                  if (recommendations.isEmpty)
                    _emptyInline(
                      'Aucune chaîne recommandée n’est disponible pour le moment.',
                    )
                  else
                    ...recommendations.map((channel) => _channelTile(channel)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUtilityPage({
    required String title,
    required TvChapIcons icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    bool showSearch = false,
  }) => Column(
    children: [
      _mainTabHeader(title, showSearch: showSearch),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              decoration: BoxDecoration(
                color: TvChapPalette.surface,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _line),
              ),
              child: Column(
                children: [
                  TvChapIcon(icon, size: 44, color: _blue),
                  SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    SizedBox(height: 16),
                    FilledButton(
                      onPressed: onAction,
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(actionLabel),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildFreeChannelsPage() {
    final channels = _channels.where((channel) => channel.isFree).toList();
    return Column(
      children: [
        _catalogSubpageHeader(
          'Chaînes gratuites',
          onBack: () => setState(() => _showFreeChannels = false),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadCatalog(loadCountries: true),
            child: channels.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(18),
                    children: [
                      _error != null
                          ? _buildError()
                          : _emptyInline(
                              'Aucune chaîne gratuite active n’est disponible pour le moment.',
                            ),
                    ],
                  )
                : CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.28,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _channelGridCard(channels[index]),
                            childCount: channels.length,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFavorites() {
    final favorites = _favoriteChannels;
    if (favorites.isEmpty) {
      if (_personalDataLoading) {
        return Column(
          children: [
            _mainTabHeader('Favoris', showSearch: true),
            Expanded(child: ChannelListSkeleton()),
          ],
        );
      }
      return _buildUtilityPage(
        title: 'Favoris',
        icon: TvChapIcons.heart,
        message:
            _personalDataError ??
            'Les chaînes que vous ajouterez à vos favoris apparaîtront ici.',
        actionLabel: 'Découvrir les chaînes',
        onAction: () => setState(() => _selectedTab = 1),
        showSearch: true,
      );
    }
    return Column(
      children: [
        _mainTabHeader('Favoris', showSearch: true),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadPersonalCatalogData,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: favorites.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: _line),
              itemBuilder: (context, index) => _favoriteTile(favorites[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _favoriteTile(Channel channel) => Row(
    children: [
      Expanded(child: _channelTile(channel)),
      IconButton(
        tooltip: 'Retirer des favoris',
        onPressed: () => _setFavorite(channel, false),
        icon: TvChapIcon(TvChapIcons.heartFilled, color: _blue, size: 20),
      ),
    ],
  );

  Widget _buildHistoryPage() {
    final history = _watchHistory;
    return Column(
      children: [
        _mainTabHeader('Historique', showSearch: true),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadPersonalCatalogData,
            child: _personalDataLoading && history.isEmpty
                ? const ChannelListSkeleton()
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      if (history.isNotEmpty)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _clearWatchHistory,
                            icon: TvChapIcon(
                              TvChapIcons.close,
                              color: _blue,
                              size: 16,
                            ),
                            label: Text('Effacer l’historique'),
                          ),
                        ),
                      if (_personalDataError != null && history.isEmpty)
                        _emptyInline(_personalDataError!)
                      else if (history.isEmpty)
                        _emptyInline('Vos dernières lectures apparaîtront ici.')
                      else
                        ...history.map((item) {
                          final channelJson = item['channel'];
                          if (channelJson is! Map) {
                            return const SizedBox.shrink();
                          }
                          final channel = Channel.fromJson(
                            Map<String, dynamic>.from(channelJson),
                          );
                          return _historyTile(channel, item);
                        }),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _historyTile(Channel channel, Map<String, dynamic> item) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: InkWell(
      onTap: () => _showChannelDetails(channel),
      borderRadius: BorderRadius.circular(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _historyThumbnail(channel, item['duration_seconds']),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  channel.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    channel.country.name,
                    ...channel.categories.map((category) => category.name),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                const SizedBox(height: 3),
                Text(
                  'Regardée le ${_formatCatalogDate(item['started_at'] as String?)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    _paymentBadge(channel.isFree),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Durée : ${_formatCatalogDuration(item['duration_seconds'])}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _muted, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _historyThumbnail(Channel channel, dynamic durationSeconds) {
    final banner = channel.bannerUrls.isEmpty
        ? null
        : _api.resolveMediaUrl(channel.bannerUrls.first);
    final logoPath = channel.logoUrl?.trim();
    final logo = logoPath == null || logoPath.isEmpty
        ? null
        : _api.resolveMediaUrl(logoPath);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 124,
        height: 76,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: TvChapPalette.surfaceRaised,
              alignment: Alignment.center,
              child: banner != null
                  ? Image.network(
                      banner,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _historyLogoFallback(logo),
                    )
                  : _historyLogoFallback(logo),
            ),
            const Center(
              child: Icon(
                Icons.play_circle_fill_rounded,
                color: Color(0xCCFFFFFF),
                size: 25,
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xCC111827),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _formatPlaybackDuration(durationSeconds),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyLogoFallback(String? logoUrl) => Center(
    child: logoUrl == null
        ? Text(
            'TV',
            style: TextStyle(color: _muted, fontWeight: FontWeight.w800),
          )
        : Image.network(
            logoUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Text(
              'TV',
              style: TextStyle(color: _muted, fontWeight: FontWeight.w800),
            ),
          ),
  );

  void _openRecommendations() => setState(() {
    _selectedTab = 0;
    _showFreeChannels = false;
    _showRecommendations = true;
  });

  void _openFreeChannelsPage() => setState(() {
    _selectedTab = 0;
    _showRecommendations = false;
    _showFreeChannels = true;
    _search = '';
    _searchController.clear();
  });

  Widget _catalogSubpageHeader(String title, {required VoidCallback onBack}) =>
      Container(
        color: TvChapPalette.surface,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Retour',
                  onPressed: onBack,
                  icon: TvChapIcon(
                    TvChapIcons.arrowBack,
                    color: _navy,
                    size: 21,
                  ),
                ),
              ),
              Center(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Rechercher',
                  onPressed: _openGlobalSearch,
                  icon: TvChapIcon(TvChapIcons.search, color: _navy, size: 21),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _channelTile(Channel channel, {bool compact = false}) => InkWell(
    onTap: () => _showChannelDetails(channel),
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 10 : 7),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.all(4),
            child: _channelLogo(
              channel,
              size: 42,
              width: 72,
              height: 42,
              radius: 13,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  channel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  channel.country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          SizedBox(width: 7),
          _paymentBadge(channel.isFree),
          SizedBox(width: 8),
          IconButton.filled(
            onPressed: () => _showChannelDetails(channel),
            style: IconButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              fixedSize: const Size(38, 38),
            ),
            icon: TvChapIcon(
              TvChapIcons.playFilled,
              color: Colors.white,
              size: 18,
            ),
            tooltip: 'Lire ${channel.name}',
          ),
        ],
      ),
    ),
  );

  Widget _paymentBadge(bool isFree) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: isFree ? const Color(0xFFD7F4DD) : const Color(0xFFDCE8FF),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(
      isFree ? 'Gratuite' : 'Payante',
      style: TextStyle(
        color: isFree ? const Color(0xFF205D35) : _navy,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _channelLogo(
    Channel channel, {
    required double size,
    double? width,
    double? height,
    double radius = 13,
  }) {
    final url = channel.logoUrl?.trim();
    final mediaUrl = url == null || url.isEmpty
        ? null
        : _api.resolveMediaUrl(url);
    return Container(
      width: width ?? size,
      height: height ?? size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TvChapPalette.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: mediaUrl == null
          ? _logoFallback(channel)
          : Image.network(
              mediaUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _logoFallback(channel),
            ),
    );
  }

  Widget _logoFallback(Channel channel) => Center(
    child: Text(
      channel.name.isEmpty ? 'TV' : channel.name.characters.first.toUpperCase(),
      style: TextStyle(color: _blue, fontSize: 20, fontWeight: FontWeight.w900),
    ),
  );

  Widget _countryFlag(Country country, {required double size}) {
    final url = country.flagUrl?.trim();
    if (url == null || url.isEmpty) {
      return Text(_flag(country.code), style: TextStyle(fontSize: size));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Image.network(
        _api.resolveMediaUrl(url),
        width: size + 5,
        height: size * .75,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            Text(_flag(country.code), style: TextStyle(fontSize: size)),
      ),
    );
  }

  Widget _buildError() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: TvChapPalette.surface,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TvChapIcon(TvChapIcons.wifiOff, color: Color(0xFFD7434B), size: 24),
        SizedBox(height: 10),
        Text(
          'Connexion indisponible',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 4),
        Text(
          _error!,
          style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
        ),
        SizedBox(height: 7),
        TextButton.icon(
          onPressed: () => _loadCatalog(loadCountries: true),
          icon: TvChapIcon(TvChapIcons.refresh, color: Colors.white, size: 16),
          label: Text('Réessayer'),
        ),
      ],
    ),
  );

  Widget _emptyCatalog({bool isFiltered = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TvChapIcon(TvChapIcons.liveTv, size: 38, color: _blue),
          SizedBox(height: 12),
          Text(
            isFiltered ? 'Aucun résultat' : 'Le catalogue se prépare',
            style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Aucune chaîne ne correspond à ces filtres.'
                : 'Les chaînes disponibles apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
          ),
          if (isFiltered)
            TextButton(
              onPressed: () => setState(() {
                _channelFilter = 'Toutes';
                _categorySlug = null;
                _searchController.clear();
                _search = '';
              }),
              child: Text('Effacer les filtres'),
            ),
        ],
      ),
    ),
  );

  Widget _emptyInline(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
    decoration: BoxDecoration(
      color: TvChapPalette.surface,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _line),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
    ),
  );

  void _showChannelDetails(Channel channel) {
    if (_searchOverlayVisible) _closeGlobalSearch();
    final similarChannels = _channels
        .where(
          (candidate) =>
              candidate.id != channel.id &&
              (candidate.country.code == channel.country.code ||
                  candidate.categories.any(
                    (category) => channel.categories.any(
                      (selected) => selected.id == category.id,
                    ),
                  )),
        )
        .take(8)
        .toList(growable: false);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ChannelDetailScreen(
          channel: channel,
          api: _api,
          similarChannels: similarChannels,
          isFavorite: _favoriteChannelIds.contains(channel.id),
          resolveMediaUrl: _api.resolveMediaUrl,
          onFavoriteChanged: (isFavorite) => _setFavorite(channel, isFavorite),
          onOpenChannel: _showChannelDetails,
          onOpenSubscriptions: _openSubscriptionsFromPlayer,
        ),
      ),
    );
  }

  void _openSubscriptionsFromPlayer() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (!mounted) return;
    setState(() {
      _selectedTab = 4;
      _subscriptionsRequest++;
    });
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );

  String _formatCatalogDate(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return 'Date inconnue';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} à $hour:$minute';
  }

  String _formatCatalogDuration(dynamic value) {
    final seconds = value is num ? value.toInt() : 0;
    if (seconds < 60) return '$seconds s';
    final minutes = seconds ~/ 60;
    if (minutes < 60) return '$minutes min';
    return '${minutes ~/ 60} h ${minutes % 60} min';
  }

  String _formatPlaybackDuration(dynamic value) {
    final seconds = value is num ? value.toInt() : 0;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    final minutePart = minutes.toString().padLeft(2, '0');
    final secondPart = remainingSeconds.toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:$minutePart:$secondPart'
        : '$minutes:$secondPart';
  }

  String _flag(String code) {
    if (code.length != 2) return code.toUpperCase();
    return code
        .toUpperCase()
        .codeUnits
        .map((unit) => String.fromCharCode(0x1F1E6 + unit - 65))
        .join();
  }

  T? _firstOrNull<T>(Iterable<T> values) =>
      values.isEmpty ? null : values.first;
}

class _ChannelDetailScreen extends StatefulWidget {
  const _ChannelDetailScreen({
    required this.channel,
    required this.api,
    required this.similarChannels,
    required this.isFavorite,
    required this.resolveMediaUrl,
    required this.onFavoriteChanged,
    required this.onOpenChannel,
    required this.onOpenSubscriptions,
  });

  final Channel channel;
  final ApiClient api;
  final List<Channel> similarChannels;
  final bool isFavorite;
  final String Function(String) resolveMediaUrl;
  final Future<bool> Function(bool isFavorite) onFavoriteChanged;
  final ValueChanged<Channel> onOpenChannel;
  final VoidCallback onOpenSubscriptions;

  @override
  State<_ChannelDetailScreen> createState() => _ChannelDetailScreenState();
}

class _ChannelDetailScreenState extends State<_ChannelDetailScreen> {
  late bool _isFavorite = widget.isFavorite;
  bool _favoriteSaving = false;
  bool _dataSaver = false;
  String _quality = 'Automatique';

  @override
  void didUpdateWidget(covariant _ChannelDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _isFavorite = widget.isFavorite;
    }
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteSaving) return;
    final nextValue = !_isFavorite;
    setState(() => _favoriteSaving = true);
    final saved = await widget.onFavoriteChanged(nextValue);
    if (!mounted) return;
    setState(() {
      _favoriteSaving = false;
      if (saved) _isFavorite = nextValue;
    });
  }

  void _showAllSimilarChannels() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Container(
          height: MediaQuery.sizeOf(context).height * .72,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          decoration: BoxDecoration(
            color: TvChapPalette.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _line,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chaînes similaires',
                style: TextStyle(
                  color: _navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  itemCount: widget.similarChannels.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    mainAxisExtent: 102,
                  ),
                  itemBuilder: (context, index) {
                    final similar = widget.similarChannels[index];
                    return _CompactChannelCard(
                      channel: similar,
                      resolveMediaUrl: widget.resolveMediaUrl,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        widget.onOpenChannel(similar);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQualitySettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: BoxDecoration(
              color: TvChapPalette.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _line,
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
                SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Qualité vidéo',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      [
                        'Automatique',
                        '1080p',
                        '720p',
                        '480p',
                        '360p',
                        '240p',
                        '144p',
                      ].map((quality) {
                        final selected = _quality == quality;
                        return ChoiceChip(
                          label: Text(quality),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _quality = quality);
                            setSheetState(() {});
                          },
                          selectedColor: TvChapPalette.surfaceRaised,
                          labelStyle: TextStyle(
                            color: selected ? _blue : _navy,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(color: selected ? _blue : _line),
                        );
                      }).toList(),
                ),
                SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Mode économie de données',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text('Privilégier une qualité vidéo plus légère'),
                  value: _dataSaver,
                  activeTrackColor: _blue,
                  onChanged: (enabled) {
                    setState(() => _dataSaver = enabled);
                    setSheetState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPlayer() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => TvPlayerScreen(
        channel: widget.channel,
        api: widget.api,
        isFavorite: _isFavorite,
        onFavoriteChanged: (isFavorite) async {
          final saved = await widget.onFavoriteChanged(isFavorite);
          if (saved && mounted) setState(() => _isFavorite = isFavorite);
          return saved;
        },
        onOpenSubscriptions: widget.onOpenSubscriptions,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final channel = widget.channel;
    return Scaffold(
      backgroundColor: TvChapPalette.surface,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Retour',
                    onPressed: () => Navigator.maybePop(context),
                    icon: TvChapIcon(
                      TvChapIcons.arrowBack,
                      color: _navy,
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Détails de la chaîne',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Partager',
                    onPressed: () => ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Chaîne ${channel.name}'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      ),
                    icon: TvChapIcon(TvChapIcons.share, color: _navy, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  _banner(),
                  SizedBox(height: 14),
                  Text(
                    channel.name,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${channel.categories.isEmpty ? 'Télévision' : channel.categories.first.name}  •  ${channel.country.name}  ${_flag(channel.country.code)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _navy, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    channel.description?.trim().isNotEmpty == true
                        ? channel.description!.trim()
                        : 'Aucune description disponible pour le moment.',
                    style: TextStyle(color: _navy, fontSize: 14, height: 1.45),
                  ),
                  SizedBox(height: 14),
                  Divider(height: 1, color: _line),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      _infoPill(TvChapIcons.liveTv, 'En direct'),
                      SizedBox(width: 8),
                      _infoPill(
                        TvChapIcons.hd,
                        'Qualité vidéo',
                        onTap: _showQualitySettings,
                      ),
                      SizedBox(width: 8),
                      _infoPill(
                        TvChapIcons.signal,
                        _dataSaver ? 'Économie active' : 'HD disponible',
                      ),
                    ],
                  ),
                  if (channel.categories.isNotEmpty) ...[
                    SizedBox(height: 20),
                    Text(
                      'Catégories',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: channel.categories
                          .map((category) => _categoryChip(category.name))
                          .toList(),
                    ),
                  ],
                  if (widget.similarChannels.isNotEmpty) ...[
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Chaînes similaires',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TvChapSeeAllButton(
                          onPressed: _showAllSimilarChannels,
                          color: _blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 104,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.similarChannels.length,
                        separatorBuilder: (_, _) => SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final similar = widget.similarChannels[index];
                          return _CompactChannelCard(
                            channel: similar,
                            resolveMediaUrl: widget.resolveMediaUrl,
                            onTap: () => widget.onOpenChannel(similar),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 10),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _favoriteSaving ? null : _toggleFavorite,
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: TvChapIcon(
                    _isFavorite ? TvChapIcons.heartFilled : TvChapIcons.heart,
                    color: Colors.white,
                    size: 19,
                  ),
                  label: Text(
                    _isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<HeroSlideData> get _channelBannerSlides {
    final channel = widget.channel;
    final slides = <HeroSlideData>[];
    final count = channel.bannerUrls.length < 3 ? channel.bannerUrls.length : 3;
    for (var index = 0; index < count; index++) {
      final imageUrl = channel.bannerUrls[index].trim();
      if (imageUrl.isEmpty) continue;
      final description = index < channel.bannerDescriptions.length
          ? channel.bannerDescriptions[index].trim()
          : '';
      slides.add((
        channel: channel,
        bannerUrl: imageUrl,
        logoUrl: channel.logoUrl?.trim().isNotEmpty == true
            ? channel.logoUrl!.trim()
            : null,
        bannerDescription: description.isEmpty ? null : description,
      ));
    }
    if (slides.isNotEmpty) return slides;
    return [
      (
        channel: channel,
        bannerUrl: null,
        logoUrl: channel.logoUrl?.trim().isNotEmpty == true
            ? channel.logoUrl!.trim()
            : null,
        bannerDescription: null,
      ),
    ];
  }

  Widget _banner() => HeroMirrorCarousel(
    key: ValueKey('channel-hero-${widget.channel.id}'),
    slides: _channelBannerSlides,
    resolveMediaUrl: widget.resolveMediaUrl,
    onTapSlide: (_) => _openPlayer(),
    showPageIndicators: false,
  );

  Widget _detailLogo(
    Channel channel, {
    required double height,
  }) {
    final source = channel.logoUrl;
    final url = source == null || source.isEmpty
        ? null
        : widget.resolveMediaUrl(source);
    if (url == null || url.isEmpty) {
      return Center(
        child: Text(
          channel.name,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            color: _blue,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }
    return Image.network(
      url,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Center(
        child: Text(
          channel.name,
          style: TextStyle(
            color: _blue,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
    );
  }

  Widget _infoPill(TvChapIcons icon, String label, {VoidCallback? onTap}) =>
      Expanded(
        child: Material(
          color: _page,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TvChapIcon(icon, color: _navy, size: 17),
                  SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _categoryChip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: TvChapPalette.surfaceRaised,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  String _flag(String code) {
    if (code.length != 2) return code.toUpperCase();
    return code
        .toUpperCase()
        .codeUnits
        .map((unit) => String.fromCharCode(0x1F1E6 + unit - 65))
        .join();
  }
}
