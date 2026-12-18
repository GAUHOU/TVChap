import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:country_picker/country_picker.dart' as phone_picker;

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_header.dart';
import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_skeleton.dart';
import '../../core/ui/tvchap_colors.dart';
import '../player/player_screen.dart';
import 'catalog_models.dart';
import 'catalog_repository.dart';
import 'hero_mirror_carousel.dart';
import '../profile/profile_screen.dart';

const _navy = Color(0xFF102A55);
const _blue = Color(0xFF183D77);
const _page = Color(0xFFF7F8FC);
const _line = Color(0xFFE4E8F1);
const _muted = Color(0xFF687794);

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
  String? _countryCode;
  String? _categorySlug;
  String _search = '';
  String _channelFilter = 'Toutes';
  String? _error;
  bool _loading = true;
  bool _showRecommendations = false;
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

  List<Category> get _countryCategories {
    return _categories;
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
      canPop: !_searchOverlayVisible && !_countryOverlayVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchOverlayVisible) _closeGlobalSearch();
        if (!didPop && _countryOverlayVisible) _closeCountrySelection();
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
                  _showRecommendations ? _buildRecommendations() : _buildHome(),
                  _buildAllChannels(),
                  _buildFavorites(),
                  _buildUtilityPage(
                    title: 'Historique',
                    icon: TvChapIcons.history,
                    message: 'Vos dernières lectures apparaîtront ici.',
                    showSearch: true,
                  ),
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

  Widget _buildBottomNavigation() => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: _line)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            _bottomItem(0, 'Accueil', TvChapIcons.home, TvChapIcons.homeFilled),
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
            _bottomItem(4, 'Profil', TvChapIcons.user, TvChapIcons.userFilled),
          ],
        ),
      ),
    ),
  );

  Widget _bottomItem(
    int index,
    String label,
    TvChapIcons icon,
    TvChapIcons activeIcon,
  ) {
    final selected = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _selectedTab = index;
          if (index == 0) _showRecommendations = false;
          if (index == 1) _categorySlug = null;
        }),
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TvChapIcon(
                selected ? activeIcon : icon,
                size: 21,
                color: selected ? _blue : _navy,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? _blue : _navy,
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
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const SizedBox(height: 8),
                if (_error != null)
                  _buildError()
                else if (_loading && _channels.isEmpty)
                  const Padding(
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
                  const SizedBox(height: 22),
                  _sectionTitle(
                    'Chaînes gratuites',
                    onSeeAll: () => _openChannels(filter: 'Gratuites'),
                  ),
                  const SizedBox(height: 10),
                  if (freeChannels.isEmpty)
                    _emptyInline(
                      _countries.isEmpty
                          ? 'Aucun pays actif. Configurez cinq chaînes gratuites actives, puis activez le pays dans le backoffice.'
                          : _error == null
                          ? 'Aucune chaîne gratuite active pour ${_selectedCountry?.name ?? 'ce pays'}. '
                                'Activez les chaînes gratuites dans le backoffice.'
                          : 'Les chaînes gratuites seront affichées dès que le catalogue sera accessible.',
                    )
                  else
                    _freeChannelRail(freeChannels),
                  const SizedBox(height: 22),
                  _sectionTitle(
                    'Les programmes',
                    onSeeAll: _programs.isEmpty ? null : _showAllPrograms,
                  ),
                  const SizedBox(height: 10),
                  _programRail(_programs),
                  const SizedBox(height: 22),
                  _sectionTitle(
                    'Recommandées pour vous',
                    onSeeAll: _openRecommendations,
                  ),
                  const SizedBox(height: 10),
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
                const TvChapIcon(TvChapIcons.globe, color: _navy, size: 17),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _selectedCountry?.name ??
                      (_countries.isEmpty ? 'Aucun pays actif' : 'Pays'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              const TvChapIcon(TvChapIcons.chevronDown, color: _navy, size: 15),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildGlobalSearchOverlay() => ColoredBox(
    color: Colors.white,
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
                prefixIcon: const SizedBox(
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
                    color: const Color(0xFFD8DBE4),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Fermer la recherche',
                      onPressed: _closeGlobalSearch,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      icon: const TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 15,
                      ),
                    ),
                  ),
                ),
                filled: true,
                fillColor: const Color(0xFFF0F2F7),
                hintStyle: const TextStyle(color: _muted, fontSize: 12),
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
                  borderSide: const BorderSide(color: _line),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _search.isEmpty
              ? const SizedBox.expand()
              : _globalSearchResults.isEmpty
              ? const Center(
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
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: _line),
                  itemBuilder: (context, index) =>
                      _channelTile(_globalSearchResults[index], compact: true),
                ),
        ),
      ],
    ),
  );

  Widget _buildCountrySelectionOverlay() => ColoredBox(
    color: Colors.white,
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
                prefixIcon: const SizedBox(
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
                    color: const Color(0xFFD8DBE4),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Fermer la sélection du pays',
                      onPressed: _closeCountrySelection,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      icon: const TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 15,
                      ),
                    ),
                  ),
                ),
                filled: true,
                fillColor: const Color(0xFFF0F2F7),
                hintStyle: const TextStyle(color: _muted, fontSize: 12),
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
                  borderSide: const BorderSide(color: _line),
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
                    style: const TextStyle(color: _muted, fontSize: 14),
                  ),
                )
              : ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredCountryOptions.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: _line),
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                country.name,
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (selected)
                              const TvChapIcon(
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            color: const Color(0xFFDDF2FB),
            alignment: Alignment.center,
            child: const TvChapIcon(TvChapIcons.liveTv, color: _blue, size: 58),
          ),
        ),
        const Padding(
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
          style: const TextStyle(
            color: _navy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -.35,
          ),
        ),
      ),
      if (onSeeAll != null)
        TextButton.icon(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: _navy,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
          ),
          iconAlignment: IconAlignment.end,
          icon: const TvChapIcon(
            TvChapIcons.arrowForward,
            color: _blue,
            size: 15,
          ),
          label: const Text(
            'Voir tout',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
    ],
  );

  Widget _freeChannelRail(List<Channel> channels) => SizedBox(
    height: 96,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: channels.length,
      separatorBuilder: (_, _) => const SizedBox(width: 9),
      itemBuilder: (context, index) => _freeChannelCard(channels[index]),
    ),
  );

  Widget _freeChannelCard(Channel channel) => InkWell(
    onTap: () => _showChannelDetails(channel),
    borderRadius: BorderRadius.circular(13),
    child: Container(
      width: 94,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A102A55),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              child: _channelLogo(
                channel,
                size: 70,
                width: 72,
                height: 50,
                radius: 9,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7ED),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TvChapIcon(
                  TvChapIcons.check,
                  color: Color(0xFF258044),
                  size: 11,
                ),
                SizedBox(width: 4),
                Text(
                  'Gratuit',
                  style: TextStyle(
                    color: Color(0xFF205D35),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _smallChannelCard(Channel channel, {required bool showStatus}) =>
      InkWell(
        onTap: () => _showChannelDetails(channel),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: 88,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _line),
          ),
          child: showStatus
              ? Column(
                  children: [
                    Expanded(
                      child: _channelLogo(
                        channel,
                        size: 42,
                        width: 72,
                        height: 42,
                        radius: 13,
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8F5DF),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Text(
                        'Gratuite',
                        style: TextStyle(
                          color: Color(0xFF205D35),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: _channelLogo(
                    channel,
                    size: 42,
                    width: 72,
                    height: 42,
                    radius: 13,
                  ),
                ),
        ),
      );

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
            separatorBuilder: (_, _) => const SizedBox(width: gap),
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
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
                  child: Row(
                    children: [
                      const Expanded(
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
                        icon: const TvChapIcon(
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
          color: const Color(0xFFE8EDF6),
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
                color: const Color(0xFFE8EDF6),
                alignment: Alignment.center,
                child: const TvChapIcon(
                  TvChapIcons.liveTv,
                  color: _blue,
                  size: 34,
                ),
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
                    color: Colors.white,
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
                      ? const TvChapIcon(
                          TvChapIcons.liveTv,
                          color: _navy,
                          size: 22,
                        )
                      : Image.network(
                          _api.resolveMediaUrl(logoUrl),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const TvChapIcon(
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
    final picks = _recommendedChannels.take(3).toList();
    if (picks.isEmpty) {
      return _emptyInline(
        'Les recommandations apparaîtront dès que des chaînes seront disponibles.',
      );
    }
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: picks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) => _recommendedChannelCard(picks[index]),
      ),
    );
  }

  Widget _recommendedChannelCard(Channel channel) => InkWell(
    onTap: () => _showChannelDetails(channel),
    borderRadius: BorderRadius.circular(13),
    child: Container(
      width: 116,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A102A55),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: _channelLogo(
                channel,
                size: 76,
                width: 92,
                height: 72,
                radius: 9,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            channel.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _navy,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            channel.country.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    ),
  );

  List<Channel> get _recommendedChannels {
    final sameCountry = _countryChannels;
    final ordered = <Channel>[
      ...sameCountry.where((channel) => channel.isFree),
      ...sameCountry.where((channel) => !channel.isFree),
      ..._channels.where((channel) => channel.country.code != _countryCode),
    ];
    return ordered.toSet().toList(growable: false);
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
                    sliver: SliverList.separated(
                      itemCount: channels.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: _line),
                      itemBuilder: (_, index) =>
                          _allChannelRow(channels[index]),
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
    color: Colors.white,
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
              backgroundColor: const Color(0xFFEEF1F7),
              side: BorderSide(color: selected ? _blue : Colors.transparent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
          );
        }).toList(),
      ),
    ),
  );

  Widget _buildRecommendations() {
    final featured = _firstOrNull(_recommendedChannels);
    final international = _channels
        .where((channel) => channel.country.code != _countryCode)
        .toList(growable: false);
    return Column(
      children: [
        _mainTabHeader('Recommandations', showSearch: true),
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
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: RecommendationSkeleton(),
                  )
                else ...[
                  _sectionTitle('★  Recommandées pour vous'),
                  const SizedBox(height: 10),
                  if (featured != null)
                    _recommendationHero(featured)
                  else
                    _emptyInline(
                      'Les recommandations apparaîtront lorsque des chaînes seront actives.',
                    ),
                  const SizedBox(height: 20),
                  _sectionTitle('Suggestions par catégorie'),
                  const SizedBox(height: 10),
                  _recommendationCategories(),
                  const SizedBox(height: 20),
                  _sectionTitle(
                    'Chaînes internationales',
                    onSeeAll: () => _showInternational(international),
                  ),
                  const SizedBox(height: 10),
                  _internationalRail(international),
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _line),
              ),
              child: Column(
                children: [
                  TvChapIcon(icon, size: 44, color: _blue),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 16),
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

  Widget _buildFavorites() {
    final favorites = _channels
        .where((channel) => _favoriteChannelIds.contains(channel.id))
        .toList(growable: false);
    if (favorites.isEmpty) {
      return _buildUtilityPage(
        title: 'Favoris',
        icon: TvChapIcons.heart,
        message:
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [...favorites.map((channel) => _channelTile(channel))],
          ),
        ),
      ],
    );
  }

  void _openRecommendations() => setState(() {
    _selectedTab = 0;
    _showRecommendations = true;
  });

  Widget _recommendationHero(Channel channel) => InkWell(
    onTap: () => _showChannelDetails(channel),
    borderRadius: BorderRadius.circular(13),
    child: Container(
      height: 228,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(
          colors: [Color(0xFF102A55), Color(0xFF244C89)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x20102A55),
            blurRadius: 13,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 14,
            top: 25,
            child: _channelLogo(channel, size: 112, radius: 13),
          ),
          Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE92D35),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Text(
                    'EN DIRECT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  channel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_flag(channel.country.code)}  ${channel.country.name}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .85),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    TvChapIcon(
                      TvChapIcons.playCircleFilled,
                      color: Colors.white,
                      size: 27,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Accéder au direct',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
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

  Widget _recommendationCategories() {
    final categories = _categories;
    if (categories.isEmpty) {
      return _emptyInline(
        'Aucune catégorie n’est encore renseignée dans le catalogue.',
      );
    }
    return GridView.builder(
      itemCount: categories.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final category = categories[index];
        final channel = _firstOrNull(
          _channels.where(
            (item) => item.categories.any(
              (categoryItem) => categoryItem.slug == category.slug,
            ),
          ),
        );
        return InkWell(
          onTap: () => _showCategoryRecommendations(category),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: _line),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (channel != null)
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: _channelLogo(
                      channel,
                      size: 42,
                      width: 52,
                      height: 42,
                      radius: 13,
                    ),
                  )
                else
                  Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEEF3FF),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: _categoryIcon(category, size: 34),
                  ),
                const SizedBox(height: 7),
                Text(
                  category.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _internationalRail(List<Channel> channels) {
    if (channels.isEmpty) {
      return _emptyInline(
        'Aucune chaîne internationale disponible pour le moment.',
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: channels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) => InkWell(
          onTap: () => _showChannelDetails(channels[index]),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 92,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _channelLogo(
                    channels[index],
                    size: 42,
                    width: 76,
                    height: 42,
                    radius: 13,
                  ),
                ),
                Text(
                  channels[index].country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  channel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  channel.country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          _paymentBadge(channel.isFree),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () => _showChannelDetails(channel),
            style: IconButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              fixedSize: const Size(38, 38),
            ),
            icon: const TvChapIcon(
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

  Widget _allChannelRow(Channel channel) => InkWell(
    onTap: () => _showChannelDetails(channel),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _channelLogo(channel, size: 54, width: 58, height: 48, radius: 9),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  channel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  channel.country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _paymentBadge(channel.isFree),
          const SizedBox(width: 4),
          IconButton.filled(
            onPressed: () => _showChannelDetails(channel),
            style: IconButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              fixedSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            icon: const TvChapIcon(
              TvChapIcons.playFilled,
              color: Colors.white,
              size: 16,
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
        color: Colors.white,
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
      style: const TextStyle(
        color: _blue,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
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

  Widget _categoryIcon(Category category, {required double size}) {
    final url = category.iconUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return Image.network(
        _api.resolveMediaUrl(url),
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => TvChapIcon(
          _iconForCategory(category),
          color: _blue,
          size: size,
          strokeWidth: 2.0,
        ),
      );
    }
    return TvChapIcon(
      _iconForCategory(category),
      color: _blue,
      size: size,
      strokeWidth: 2.0,
    );
  }

  TvChapIcons _iconForCategory(Category category) {
    final value = '${category.slug} ${category.name}'
        .toLowerCase()
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll('ç', 'c');
    if (value.contains('general')) {
      return TvChapIcons.liveTv;
    }
    if (value.contains('info') || value.contains('actu')) {
      return TvChapIcons.newspaper;
    }
    if (value.contains('sport')) {
      return TvChapIcons.trophy;
    }
    if (value.contains('film') ||
        value.contains('cin') ||
        value.contains('serie')) {
      return TvChapIcons.film;
    }
    if (value.contains('divert')) {
      return TvChapIcons.sparkles;
    }
    if (value.contains('mus')) {
      return TvChapIcons.music;
    }
    if (value.contains('relig') ||
        value.contains('foi') ||
        value.contains('spirit')) {
      return TvChapIcons.sun;
    }
    if (value.contains('educ')) {
      return TvChapIcons.graduationCap;
    }
    if (value.contains('econ') || value.contains('finan')) {
      return TvChapIcons.trendingUp;
    }
    if (value.contains('enfant') ||
        value.contains('jeun') ||
        value.contains('kid')) {
      return TvChapIcons.smile;
    }
    if (value.contains('cult') || value.contains('art')) {
      return TvChapIcons.palette;
    }
    if (value.contains('cuisin') || value.contains('gastro')) {
      return TvChapIcons.utensils;
    }
    return TvChapIcons.tv;
  }

  Widget _buildError() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TvChapIcon(
          TvChapIcons.wifiOff,
          color: Color(0xFFD7434B),
          size: 24,
        ),
        const SizedBox(height: 10),
        const Text(
          'Connexion indisponible',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          _error!,
          style: const TextStyle(color: _muted, fontSize: 12, height: 1.45),
        ),
        const SizedBox(height: 7),
        TextButton.icon(
          onPressed: () => _loadCatalog(loadCountries: true),
          icon: const TvChapIcon(
            TvChapIcons.refresh,
            color: Colors.white,
            size: 16,
          ),
          label: const Text('Réessayer'),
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
          const TvChapIcon(TvChapIcons.liveTv, size: 38, color: _blue),
          const SizedBox(height: 12),
          Text(
            isFiltered ? 'Aucun résultat' : 'Le catalogue se prépare',
            style: const TextStyle(color: _navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Aucune chaîne ne correspond à ces filtres.'
                : 'Les chaînes disponibles apparaîtront ici.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.45),
          ),
          if (isFiltered)
            TextButton(
              onPressed: () => setState(() {
                _channelFilter = 'Toutes';
                _categorySlug = null;
                _searchController.clear();
                _search = '';
              }),
              child: const Text('Effacer les filtres'),
            ),
        ],
      ),
    ),
  );

  Widget _emptyInline(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _line),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: _muted, fontSize: 11, height: 1.4),
    ),
  );

  void _openChannels({String? category, String? filter}) => setState(() {
    _selectedTab = 1;
    _categorySlug = category;
    _channelFilter = filter ?? 'Toutes';
  });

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
          onFavoriteChanged: (isFavorite) => setState(() {
            if (isFavorite) {
              _favoriteChannelIds.add(channel.id);
            } else {
              _favoriteChannelIds.remove(channel.id);
            }
          }),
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

  void _showCategoryRecommendations(Category category) {
    final channels = _channels
        .where(
          (channel) =>
              channel.categories.any((item) => item.slug == category.slug),
        )
        .toList(growable: false);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                category.name,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (channels.isEmpty)
              _emptyInline(
                'Aucune chaîne active ne correspond à cette catégorie.',
              )
            else
              ...channels.map((channel) => _channelTile(channel)),
          ],
        ),
      ),
    );
  }

  void _showInternational(List<Channel> channels) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Chaînes internationales',
                style: TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (channels.isEmpty)
              _emptyInline('Aucune chaîne internationale n’est encore active.')
            else
              ...channels.map((channel) => _channelTile(channel)),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );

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
  final ValueChanged<bool> onFavoriteChanged;
  final ValueChanged<Channel> onOpenChannel;
  final VoidCallback onOpenSubscriptions;

  @override
  State<_ChannelDetailScreen> createState() => _ChannelDetailScreenState();
}

class _ChannelDetailScreenState extends State<_ChannelDetailScreen> {
  late bool _isFavorite = widget.isFavorite;
  bool _dataSaver = false;
  String _quality = 'Automatique';

  void _showQualitySettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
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
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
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
                      icon: const TvChapIcon(
                        TvChapIcons.close,
                        color: _navy,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                          selectedColor: const Color(0xFFDCE8FF),
                          labelStyle: TextStyle(
                            color: selected ? _blue : _navy,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(color: selected ? _blue : _line),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Mode économie de données',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Privilégier une qualité vidéo plus légère',
                  ),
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
        onFavoriteChanged: (isFavorite) {
          setState(() => _isFavorite = isFavorite);
          widget.onFavoriteChanged(isFavorite);
        },
        onOpenSubscriptions: widget.onOpenSubscriptions,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final channel = widget.channel;
    return Scaffold(
      backgroundColor: Colors.white,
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
                    icon: const TvChapIcon(
                      TvChapIcons.arrowBack,
                      color: _navy,
                      size: 22,
                    ),
                  ),
                  const Expanded(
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
                    icon: const TvChapIcon(
                      TvChapIcons.share,
                      color: _navy,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  _banner(),
                  const SizedBox(height: 14),
                  Text(
                    channel.name,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${channel.categories.isEmpty ? 'Télévision' : channel.categories.first.name}  •  ${channel.country.name}  ${_flag(channel.country.code)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _navy, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    channel.description?.trim().isNotEmpty == true
                        ? channel.description!.trim()
                        : 'Aucune description disponible pour le moment.',
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: _line),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _infoPill(TvChapIcons.liveTv, 'En direct'),
                      const SizedBox(width: 8),
                      _infoPill(
                        TvChapIcons.hd,
                        'Qualité vidéo',
                        onTap: _showQualitySettings,
                      ),
                      const SizedBox(width: 8),
                      _infoPill(
                        TvChapIcons.signal,
                        _dataSaver ? 'Économie active' : 'HD disponible',
                      ),
                    ],
                  ),
                  if (channel.categories.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Catégories',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: channel.categories
                          .map((category) => _categoryChip(category.name))
                          .toList(),
                    ),
                  ],
                  if (widget.similarChannels.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Chaînes similaires',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('Voir tout →'),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.similarChannels.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 9),
                        itemBuilder: (context, index) {
                          final similar = widget.similarChannels[index];
                          return InkWell(
                            onTap: () => widget.onOpenChannel(similar),
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              width: 88,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: _line),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: _detailLogo(similar, height: 42),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: similar.isFree
                                          ? const Color(0xFFD8F5DF)
                                          : const Color(0xFFDCE8FF),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Text(
                                      similar.isFree ? 'Gratuite' : 'Payante',
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                  onPressed: () {
                    setState(() => _isFavorite = !_isFavorite);
                    widget.onFavoriteChanged(_isFavorite);
                  },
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
                    style: const TextStyle(fontSize: 15),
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
    showChannelName: false,
    showChannelLogo: true,
    showPlayButton: true,
    showPageIndicators: false,
    onPlay: _openPlayer,
  );

  Widget _detailLogo(
    Channel channel, {
    required double height,
    bool onDark = false,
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
            color: onDark ? Colors.white : _blue,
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
            color: onDark ? Colors.white : _blue,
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
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TvChapIcon(icon, color: _navy, size: 17),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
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
      color: const Color(0xFFE9ECF4),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: _navy,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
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
