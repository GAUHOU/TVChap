import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_header.dart';
import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_skeleton.dart';
import '../auth/auth_widgets.dart';
import '../auth/auth_state.dart';
import '../auth/login_screen.dart';
import '../catalog/catalog_models.dart';

const _profileNavy = Color(0xFF102A55);
const _profileBlue = Color(0xFF183D77);
const _profilePale = Color(0xFFF0F3FA);
const _profileLine = Color(0xFFE3E8F2);
const _profileMuted = Color(0xFF63728E);
const _paymentProviders = <Map<String, String?>>[
  {
    'code': 'orange_money',
    'name': 'Orange Money',
    'subtitle': 'Rapide et sécurisé',
    'asset': 'assets/paie/orange_money.png',
  },
  {
    'code': 'mtn_momo',
    'name': 'MTN Mobile Money',
    'subtitle': 'Simple et fiable',
    'asset': 'assets/paie/mtn.png',
  },
  {
    'code': 'moov_money',
    'name': 'Moov Money',
    'subtitle': 'Accessible partout',
    'asset': 'assets/paie/moov.png',
  },
  {
    'code': 'wave',
    'name': 'Wave',
    'subtitle': 'Facile et rapide',
    'asset': 'assets/paie/wave.png',
  },
  {
    'code': 'card',
    'name': 'Carte bancaire',
    'subtitle': 'Visa, Mastercard',
    'asset': null,
  },
];

enum _ProfilePage {
  home,
  edit,
  subscriptions,
  plans,
  payment,
  paymentInstructions,
  payments,
  usage,
  notifications,
  devices,
  settings,
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.api,
    required this.onOpenTab,
    required this.onOpenSearch,
    required this.onImmersiveSubpageChanged,
    this.initialShowSubscriptions = false,
    this.subscriptionsRequest = 0,
  });

  final ApiClient api;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenSearch;
  final ValueChanged<bool> onImmersiveSubpageChanged;
  final bool initialShowSubscriptions;
  final int subscriptionsRequest;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late _ProfilePage _page = widget.initialShowSubscriptions
      ? _ProfilePage.subscriptions
      : _ProfilePage.home;
  Map<String, dynamic>? _user;
  List<Country> _countries = const [];
  List<Map<String, dynamic>> _subscriptions = const [];
  List<Map<String, dynamic>> _plans = const [];
  List<Map<String, dynamic>> _payments = const [];
  List<Map<String, dynamic>> _history = const [];
  List<Map<String, dynamic>> _notifications = const [];
  List<Map<String, dynamic>> _devices = const [];
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _countryId;
  String _language = 'fr';
  String? _editingProfileField;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  Map<String, dynamic>? _selectedPlan;
  String? _selectedPaymentMethod;

  String? get _token => AuthState.instance.accessToken;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subscriptionsRequest != oldWidget.subscriptionsRequest &&
        widget.subscriptionsRequest > 0) {
      setState(() => _page = _ProfilePage.subscriptions);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<dynamic> _tryGet(
    String path, {
    bool authenticated = true,
    Map<String, String?> query = const {},
  }) async {
    try {
      return await widget.api.get(
        path,
        query: query,
        bearerToken: authenticated ? _token : null,
      );
    } on Object {
      return null;
    }
  }

  List<Map<String, dynamic>> _maps(dynamic value) => value is List
      ? value
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
      : const [];

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final values = await Future.wait([
      _tryGet('auth/me'),
      _tryGet('catalog/countries', authenticated: false),
      _tryGet('subscriptions/me'),
      _tryGet('subscriptions/plans', authenticated: false),
      _tryGet('users/me/payments'),
      _tryGet('users/me/history', query: const {'limit': '100'}),
      _tryGet('users/me/notifications'),
      _tryGet('users/me/devices'),
    ]);
    if (!mounted) return;
    final user = values[0] is Map
        ? Map<String, dynamic>.from(values[0] as Map)
        : null;
    final countryList = values[1] is List
        ? (values[1] as List)
              .whereType<Map>()
              .map((item) => Country.fromJson(Map<String, dynamic>.from(item)))
              .toList()
        : <Country>[];
    setState(() {
      _user = user;
      _countries = countryList;
      _subscriptions = _maps(values[2]);
      _plans = _maps(values[3]);
      _payments = _maps(values[4]);
      _history = _maps(values[5]);
      _notifications = _maps(values[6]);
      _devices = _maps(values[7]);
      _loading = false;
      _error = user == null ? 'Votre profil n’a pas pu être chargé.' : null;
      _nameController.text = user?['display_name'] as String? ?? '';
      _emailController.text = user?['email'] as String? ?? '';
      _phoneController.text = user?['phone_number'] as String? ?? '';
      _countryId = user?['preferred_country_id'] as String?;
      _language = user?['preferred_language'] as String? ?? 'fr';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _saveProfile() async {
    final displayName = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    if (displayName.isEmpty || email.isEmpty) {
      _showMessage('Renseignez votre nom et votre adresse e-mail.');
      return;
    }
    setState(() => _saving = true);
    try {
      final result =
          await widget.api.patch(
                'users/me/profile',
                bearerToken: _token,
                body: {
                  'display_name': displayName,
                  'email': email,
                  'phone_number': phone.isEmpty ? null : phone,
                  'preferred_country_id': _countryId,
                  'preferred_language': _language,
                },
              )
              as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _user = result;
        _page = _ProfilePage.home;
        _editingProfileField = null;
      });
      _showMessage('Votre profil a été mis à jour.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) _showMessage('La mise à jour a échoué. Réessayez.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final refreshToken = AuthState.instance.refreshToken;
    try {
      if (refreshToken != null) {
        await widget.api.post(
          'auth/logout',
          body: {'refresh_token': refreshToken},
          bearerToken: _token,
        );
      }
    } on Object {
      // Local credentials are cleared even if the server cannot be reached.
    }
    await AuthState.instance.clearTokens();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _requestDeletion() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Demander la suppression du compte ?'),
        content: const Text(
          'Votre demande sera transmise à TVChap. Vous pourrez continuer à utiliser votre compte pendant son traitement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Envoyer la demande'),
          ),
        ],
      ),
    );
    if (accepted != true) return;
    try {
      await widget.api.post(
        'users/me/deletion-request',
        body: const {},
        bearerToken: _token,
      );
      if (mounted) _showMessage('Votre demande de suppression a été envoyée.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_page == _ProfilePage.home) {
      return ColoredBox(color: Colors.white, child: _buildHome());
    }
    final title = switch (_page) {
      _ProfilePage.edit => 'Modifier mon profil',
      _ProfilePage.subscriptions => 'Mes abonnements',
      _ProfilePage.plans => 'Choisir un forfait',
      _ProfilePage.payment => 'Paiement',
      _ProfilePage.paymentInstructions => _paymentMethodTitle,
      _ProfilePage.payments => 'Mes paiements',
      _ProfilePage.usage => 'Ma consommation Internet',
      _ProfilePage.notifications => 'Notifications',
      _ProfilePage.devices => 'Appareils connectés',
      _ProfilePage.settings => 'Paramètres',
      _ProfilePage.home => 'Profil',
    };
    return ColoredBox(
      color: Colors.white,
      child: Column(
        children: [
          _pageHeader(title),
          Expanded(
            child: switch (_page) {
              _ProfilePage.edit => _buildEditPage(),
              _ProfilePage.subscriptions => _buildSubscriptionsPage(),
              _ProfilePage.plans => _buildPlansPage(),
              _ProfilePage.payment => _buildPaymentPage(),
              _ProfilePage.paymentInstructions =>
                _buildPaymentInstructionsPage(),
              _ProfilePage.payments => _buildPaymentsPage(),
              _ProfilePage.usage => _buildUsagePage(),
              _ProfilePage.notifications => _buildNotificationsPage(),
              _ProfilePage.devices => _buildDevicesPage(),
              _ProfilePage.settings => _buildSettingsPage(),
              _ProfilePage.home => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }

  Widget _pageHeader(String title) => Container(
    height: 52,
    color: Colors.white,
    child: Row(
      children: [
        IconButton(
          tooltip: 'Retour',
          onPressed: _backFromProfileSubpage,
          icon: const TvChapIcon(TvChapIcons.arrowBack, color: _profileNavy),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _profileNavy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );

  void _backFromProfileSubpage() {
    if (_page == _ProfilePage.paymentInstructions) {
      widget.onImmersiveSubpageChanged(false);
    }
    setState(() {
      _page = switch (_page) {
        _ProfilePage.paymentInstructions => _ProfilePage.payment,
        _ProfilePage.payment => _ProfilePage.plans,
        _ProfilePage.plans => _ProfilePage.subscriptions,
        _ => _ProfilePage.home,
      };
    });
  }

  Map<String, String?>? get _selectedProvider {
    for (final provider in _paymentProviders) {
      if (provider['code'] == _selectedPaymentMethod) return provider;
    }
    return null;
  }

  String get _paymentMethodTitle =>
      _selectedProvider?['name'] ?? 'Détails du paiement';

  Widget _buildHome() => Column(
    children: [
      TvChapHeader(
        onSearch: widget.onOpenSearch,
        onNotifications: () =>
            setState(() => _page = _ProfilePage.notifications),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _loadProfile,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            children: [
              if (_loading && _user == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8, bottom: 20),
                  child: ProfileSkeleton(),
                )
              else if (_user == null && _token == null)
                _guestProfileCard()
              else if (_error != null)
                _errorCard(_error!, onRetry: _loadProfile)
              else ...[
                _userCard(),
                const SizedBox(height: 12),
                _subscriptionSummary(),
                const SizedBox(height: 20),
                const _SectionLabel('Mon compte'),
                const SizedBox(height: 8),
                _menuCard([
                  _MenuItem(
                    'Mes informations',
                    TvChapIcons.user,
                    () => _open(_ProfilePage.edit),
                  ),
                  _MenuItem(
                    'Mon abonnement',
                    TvChapIcons.crown,
                    () => _open(_ProfilePage.subscriptions),
                  ),
                  _MenuItem(
                    'Mes paiements',
                    TvChapIcons.creditCard,
                    () => _open(_ProfilePage.payments),
                  ),
                  _MenuItem(
                    'Ma consommation Internet',
                    TvChapIcons.barChart,
                    () => _open(_ProfilePage.usage),
                  ),
                  _MenuItem(
                    'Mes favoris',
                    TvChapIcons.heart,
                    () => widget.onOpenTab(2),
                  ),
                  _MenuItem(
                    'Mon historique',
                    TvChapIcons.history,
                    () => widget.onOpenTab(3),
                  ),
                  _MenuItem(
                    'Paramètres',
                    TvChapIcons.settings,
                    () => _open(_ProfilePage.settings),
                  ),
                  _MenuItem(
                    'Notifications',
                    TvChapIcons.bell,
                    () => _open(_ProfilePage.notifications),
                  ),
                  _MenuItem(
                    'Appareils connectés',
                    TvChapIcons.smartphone,
                    () => _open(_ProfilePage.devices),
                  ),
                  _MenuItem(
                    'Demander la suppression du compte',
                    TvChapIcons.userX,
                    _requestDeletion,
                  ),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const TvChapIcon(
                      TvChapIcons.logOut,
                      color: _profileBlue,
                    ),
                    label: const Text('Se déconnecter'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _profileBlue,
                      backgroundColor: const Color(0xFFE8EDF8),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  Widget _guestProfileCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _profileLine),
    ),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 27,
          backgroundColor: _profilePale,
          child: TvChapIcon(TvChapIcons.user, color: _profileBlue, size: 25),
        ),
        const SizedBox(height: 12),
        const Text(
          'Vous naviguez en invité',
          style: TextStyle(
            color: _profileNavy,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Connectez-vous pour accéder à votre profil, vos favoris et votre historique.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _profileMuted, fontSize: 12, height: 1.45),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _profileBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: const Text('Se connecter'),
          ),
        ),
      ],
    ),
  );

  Widget _userCard() {
    final user = _user ?? const <String, dynamic>{};
    final name = (user['display_name'] as String?)?.trim();
    final email = user['email'] as String? ?? 'Adresse e-mail non renseignée';
    final phone = user['phone_number'] as String? ?? 'Téléphone non renseigné';
    return InkWell(
      onTap: () => _open(_ProfilePage.edit),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _profilePale,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            _profileAvatar(size: 92, background: const Color(0xFFDCE4F3)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name?.isNotEmpty == true ? name! : 'Utilisateur TVChap',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: _profileNavy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _profileNavy),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const TvChapIcon(
                        TvChapIcons.phone,
                        size: 13,
                        color: _profileMuted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _profileNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const TvChapIcon(
              TvChapIcons.chevronRight,
              color: _profileNavy,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileAvatar({double size = 56, Color background = _profilePale}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: TvChapIcon(
          TvChapIcons.userFilled,
          size: size * .52,
          color: _profileBlue,
        ),
      );

  Map<String, dynamic>? get _activeSubscription {
    for (final subscription in _subscriptions) {
      if (subscription['status'] == 'active') return subscription;
    }
    return null;
  }

  Widget _subscriptionSummary() {
    final subscription = _activeSubscription;
    final plan = subscription?['plan'] is Map
        ? Map<String, dynamic>.from(subscription!['plan'] as Map)
        : null;
    final active = subscription != null;
    return InkWell(
      onTap: () => _open(_ProfilePage.subscriptions),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_profileBlue, _profileNavy],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const TvChapIcon(
                    TvChapIcons.crown,
                    color: Color(0xFFFFC94A),
                    size: 25,
                  ),
                  const SizedBox(height: 3),
                  const TvChapIcon(
                    TvChapIcons.clock,
                    color: Colors.white,
                    size: 17,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    active ? 'Abonnement Actif' : 'Aucun abonnement actif',
                    style: const TextStyle(
                      color: Color(0xFF8FE59C),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    plan?['name'] as String? ?? 'Découvrez nos formules',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subscription?['expires_at'] != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      'Expire le : ${_formatDate(subscription!['expires_at'] as String)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFD8F5DF)
                      : const Color(0xFFE8EBF2),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  active ? 'Actif' : 'Inactif',
                  style: TextStyle(
                    color: active ? const Color(0xFF205D35) : _profileNavy,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            const TvChapIcon(
              TvChapIcons.chevronRight,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuCard(List<_MenuItem> items) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _profileLine),
    ),
    child: Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _menuRow(items[i]),
          if (i != items.length - 1)
            const Padding(
              padding: EdgeInsets.only(left: 52),
              child: Divider(height: 1, color: _profileLine),
            ),
        ],
      ],
    ),
  );

  Widget _menuRow(_MenuItem item) => InkWell(
    onTap: item.action,
    borderRadius: BorderRadius.circular(13),
    child: SizedBox(
      height: 45,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Center(
                child: TvChapIcon(item.icon, color: _profileNavy, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _profileNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const TvChapIcon(
              TvChapIcons.chevronRight,
              color: _profileNavy,
              size: 19,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildEditPage() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          children: [
            Center(
              child: Column(
                children: [
                  _profileAvatar(
                    size: 100,
                    background: const Color(0xFFE6EAF2),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Photo de profil',
                    style: TextStyle(color: _profileMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _profileField(
              'Nom complet',
              _nameController,
              TvChapIcons.user,
              fieldKey: 'name',
              keyboardType: TextInputType.name,
            ),
            _profileField(
              'Adresse e-mail',
              _emailController,
              TvChapIcons.mail,
              fieldKey: 'email',
              keyboardType: TextInputType.emailAddress,
            ),
            _profileField(
              'Numéro de téléphone',
              _phoneController,
              TvChapIcons.phone,
              fieldKey: 'phone',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 3),
            const _SectionLabel('Informations complémentaires'),
            const SizedBox(height: 9),
            _countryProfileField(),
            const SizedBox(height: 10),
            _languageProfileField(),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AuthPrimaryButton(
            label: 'Enregistrer les modifications',
            onPressed: _saving ? null : _saveProfile,
            loading: _saving,
          ),
        ),
      ),
    ],
  );

  Widget _profileField(
    String label,
    TextEditingController controller,
    TvChapIcons icon, {
    required String fieldKey,
    TextInputType? keyboardType,
  }) {
    final editing = _editingProfileField == fieldKey;
    if (editing) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 4),
              child: Text(
                label,
                style: const TextStyle(color: _profileMuted, fontSize: 11),
              ),
            ),
            AuthField(
              controller: controller,
              hint: label,
              icon: icon,
              keyboardType: keyboardType,
              autofocus: true,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      );
    }
    return InkWell(
      onTap: () => setState(() => _editingProfileField = fieldKey),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _profileLine)),
        ),
        child: Row(
          children: [
            TvChapIcon(icon, color: _profileNavy, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: _profileMuted, fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    controller.text.isEmpty ? 'Non renseigné' : controller.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _profileNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _countryProfileField() {
    final country = _countries
        .where((item) => item.id == _countryId)
        .firstOrNull;
    if (_editingProfileField == 'country') {
      return DropdownButtonFormField<String>(
        initialValue: _countries.any((item) => item.id == _countryId)
            ? _countryId
            : null,
        decoration: _profileInputDecoration(
          'Pays de résidence',
          TvChapIcons.globe,
        ),
        items: _countries
            .map(
              (item) => DropdownMenuItem(
                value: item.id,
                child: Text('${_countryFlag(item.code)}  ${item.name}'),
              ),
            )
            .toList(),
        onChanged: (value) => setState(() => _countryId = value),
      );
    }
    return InkWell(
      onTap: () => setState(() => _editingProfileField = 'country'),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _profileLine),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            const TvChapIcon(TvChapIcons.globe, color: _profileNavy, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                country == null
                    ? 'Pays de résidence'
                    : '${_countryFlag(country.code)}  ${country.name}',
                style: TextStyle(
                  color: country == null ? _profileMuted : _profileNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const TvChapIcon(
              TvChapIcons.chevronDown,
              color: _profileMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _languageProfileField() {
    if (_editingProfileField == 'language') {
      return DropdownButtonFormField<String>(
        initialValue: _language,
        decoration: _profileInputDecoration(
          'Langue préférée',
          TvChapIcons.globe,
        ),
        items: const [
          DropdownMenuItem(value: 'fr', child: Text('Français')),
          DropdownMenuItem(value: 'en', child: Text('English')),
        ],
        onChanged: (value) => setState(() => _language = value ?? 'fr'),
      );
    }
    return InkWell(
      onTap: () => setState(() => _editingProfileField = 'language'),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _profileLine),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            const TvChapIcon(TvChapIcons.globe, color: _profileNavy, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Langue préférée',
                    style: TextStyle(color: _profileMuted, fontSize: 10),
                  ),
                  Text(
                    _language == 'fr' ? 'Français' : 'English',
                    style: const TextStyle(
                      color: _profileNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const TvChapIcon(
              TvChapIcons.chevronDown,
              color: _profileMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _profileInputDecoration(
    String label,
    TvChapIcons icon,
  ) => InputDecoration(
    labelText: label,
    prefixIcon: SizedBox(
      width: 44,
      height: 44,
      child: Center(child: TvChapIcon(icon, color: _profileNavy, size: 20)),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: authBorder, width: 1.1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: authBorder, width: 1.1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: authBlue, width: 1.4),
    ),
  );

  Widget _buildSubscriptionsPage() {
    final active = _activeSubscription;
    final activePlan = active?['plan'] is Map
        ? Map<String, dynamic>.from(active!['plan'] as Map)
        : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      children: [
        if (active == null)
          _subscriptionEmptyHero()
        else
          _activeSubscriptionHero(active, activePlan),
        if (active != null) ...[
          const SizedBox(height: 10),
          _remainingSubscriptionCard(active['expires_at'] as String?),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: _showPlanOptions,
              icon: const TvChapIcon(
                TvChapIcons.refresh,
                color: Colors.white,
                size: 19,
              ),
              label: const Text('Renouveler mon abonnement'),
              style: FilledButton.styleFrom(
                backgroundColor: _profileBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Détails de l’abonnement',
            style: TextStyle(
              color: _profileNavy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _subscriptionDetails(active, activePlan),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _showPlanOptions,
          icon: const TvChapIcon(
            TvChapIcons.wallet,
            color: _profileBlue,
            size: 19,
          ),
          label: const Text('Voir tous les forfaits'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _profileBlue,
            minimumSize: const Size.fromHeight(46),
            side: const BorderSide(color: _profileBlue),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _sectionHeader(
          'Historique de mes abonnements',
          action: 'Voir tout',
          onTap: () =>
              _showMessage('Tous les abonnements disponibles sont affichés.'),
        ),
        const SizedBox(height: 8),
        if (_subscriptions.isEmpty)
          _emptyCard(
            'Aucun abonnement',
            'Votre historique d’abonnement sera affiché ici.',
            TvChapIcons.calendar,
          )
        else
          ..._subscriptions.map(_subscriptionTile),
        const SizedBox(height: 18),
        _sectionHeader(
          'Mes paiements',
          action: 'Voir tout',
          onTap: () => _open(_ProfilePage.payments),
        ),
        const SizedBox(height: 8),
        if (_payments.isEmpty)
          _emptyCard(
            'Aucun paiement',
            'Les transactions apparaîtront après votre premier paiement.',
            TvChapIcons.creditCard,
          )
        else
          ..._payments.take(3).map(_paymentTile),
      ],
    );
  }

  Widget _activeSubscriptionHero(
    Map<String, dynamic> subscription,
    Map<String, dynamic>? plan,
  ) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _profilePale,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 33,
          backgroundColor: Color(0xFFD8F5DF),
          child: TvChapIcon(
            TvChapIcons.crown,
            color: Color(0xFF139447),
            size: 31,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF70E99A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Abonnement actif',
                  style: TextStyle(
                    color: Color(0xFF064A2A),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                plan?['name'] as String? ?? 'Formule active',
                style: const TextStyle(
                  color: _profileNavy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${_formatAmount(plan?['price_amount'])} ${_currencyLabel(plan?['currency'])}',
                style: const TextStyle(
                  color: _profileNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const TvChapIcon(
                    TvChapIcons.calendar,
                    color: _profileNavy,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Expire le : ${_formatDate(subscription['expires_at'] as String?)}',
                      style: const TextStyle(color: _profileNavy, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _subscriptionDetails(
    Map<String, dynamic> subscription,
    Map<String, dynamic>? plan,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _profileLine),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        _subscriptionDetailRow(
          'Formule',
          plan?['name'] as String? ?? 'TVChap',
          TvChapIcons.wallet,
        ),
        _subscriptionDetailRow(
          'Prix du forfait',
          '${_formatAmount(plan?['price_amount'])} ${_currencyLabel(plan?['currency'])}',
          TvChapIcons.creditCard,
        ),
        _subscriptionDetailRow(
          'Date d’activation',
          _formatDate(subscription['starts_at'] as String?),
          TvChapIcons.calendar,
        ),
        _subscriptionDetailRow(
          'Date d’expiration',
          _formatDate(subscription['expires_at'] as String?),
          TvChapIcons.calendar,
        ),
        _subscriptionDetailRow(
          'Statut',
          _localizedStatus(subscription['status'] as String? ?? 'active'),
          TvChapIcons.check,
          isLast: true,
        ),
      ],
    ),
  );

  Widget _subscriptionDetailRow(
    String label,
    String value,
    TvChapIcons icon, {
    bool isLast = false,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 42),
    decoration: BoxDecoration(
      border: isLast
          ? null
          : const Border(bottom: BorderSide(color: _profileLine)),
    ),
    child: Row(
      children: [
        TvChapIcon(icon, color: _profileNavy, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _profileNavy, fontSize: 13),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _profileNavy,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _subscriptionEmptyHero() => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: _profilePale,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: Color(0xFFDCEBDD),
              child: TvChapIcon(
                TvChapIcons.crown,
                color: Color(0xFF158B4A),
                size: 34,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aucun abonnement actif',
                    style: TextStyle(
                      color: _profileNavy,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Découvrez les formules TVChap',
                    style: TextStyle(color: _profileNavy, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            onPressed: _showPlanOptions,
            style: FilledButton.styleFrom(backgroundColor: _profileBlue),
            child: const Text('Découvrir les formules'),
          ),
        ),
      ],
    ),
  );

  Widget _remainingSubscriptionCard(String? expiresAt) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: _profilePale,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        const TvChapIcon(TvChapIcons.clock, color: _profileBlue, size: 22),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Temps restant',
            style: TextStyle(color: _profileNavy, fontSize: 13),
          ),
        ),
        Text(
          _remainingDuration(expiresAt),
          style: const TextStyle(
            color: _profileNavy,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        const TvChapIcon(
          TvChapIcons.chevronRight,
          color: _profileNavy,
          size: 18,
        ),
      ],
    ),
  );

  String _remainingDuration(String? expiresAt) {
    final end = DateTime.tryParse(expiresAt ?? '')?.toLocal();
    if (end == null) return '—';
    final remaining = end.difference(DateTime.now());
    if (!remaining.isNegative && remaining != Duration.zero) {
      if (remaining.inDays > 0) {
        return '${remaining.inDays}j ${remaining.inHours.remainder(24)}h';
      }
      if (remaining.inHours > 0) {
        return '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}min';
      }
      return '${remaining.inMinutes} min';
    }
    return 'Expiré';
  }

  void _showPlanOptions() {
    if (_plans.isEmpty) {
      _showMessage('Aucune formule active n’est disponible pour le moment.');
      return;
    }
    setState(() {
      _selectedPlan ??= _plans.first;
      _page = _ProfilePage.plans;
    });
  }

  Widget _buildPlansPage() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          children: [
            Container(
              height: 130,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF1D4F99),
                    Color(0xFF123D7D),
                    Color(0xFF0B285C),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    right: 0,
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .12),
                        ),
                      ),
                      child: Center(
                        child: TvChapIcon(
                          TvChapIcons.playFilled,
                          color: Colors.white.withValues(alpha: .32),
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/brand/tvchap-logo-white.png',
                        height: 64,
                        width: 145,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Un accès simple, rapide et économique\nà vos chaînes préférées !',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.08,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nos forfaits',
              style: TextStyle(
                color: _profileNavy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ..._plans.map(_planOptionTile),
          ],
        ),
      ),
      _flowFooterButton(
        label: 'Continuer',
        icon: TvChapIcons.arrowForward,
        onPressed: _selectedPlan == null
            ? null
            : () => setState(() {
                _selectedPaymentMethod ??= _paymentProviders.first['code'];
                _page = _ProfilePage.payment;
              }),
      ),
    ],
  );

  Widget _planOptionTile(Map<String, dynamic> plan) {
    final selected = _selectedPlan?['id'] == plan['id'];
    final isMini = (plan['slug'] as String? ?? '') == 'mini';
    final duration = plan['duration_seconds'] is num
        ? (plan['duration_seconds'] as num).toInt()
        : 0;
    final days = duration ~/ (24 * 3600);
    final durationLabel = duration < 2 * 24 * 3600
        ? '${duration ~/ 3600} heures'
        : '$days ${days == 1 ? 'jour' : 'jours'}';
    return InkWell(
      onTap: () => setState(() => _selectedPlan = plan),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? _profileBlue : _profileLine,
            width: selected ? 1.4 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D102A55),
              blurRadius: 7,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            TvChapIcon(
              (plan['slug'] as String? ?? '') == 'mini'
                  ? TvChapIcons.clock
                  : TvChapIcons.calendar,
              size: 21,
              color: _profileBlue,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          plan['name'] as String? ?? 'Forfait TVChap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _profileNavy,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    durationLabel,
                    style: const TextStyle(color: _profileMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (isMini)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _profileBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Le plus rapide',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_formatAmount(plan['price_amount'])} ${_currencyLabel(plan['currency'])}',
                      style: const TextStyle(
                        color: _profileNavy,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TvChapIcon(
                      selected
                          ? TvChapIcons.radioChecked
                          : TvChapIcons.radioOff,
                      size: 20,
                      color: selected ? _profileBlue : _profileMuted,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentPage() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          children: [
            _paymentSummaryCard(),
            const SizedBox(height: 18),
            const Text(
              '1. Choisissez un moyen de paiement',
              style: TextStyle(
                color: _profileNavy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ..._paymentProviders.map(_paymentProviderTile),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF1FF),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: _profileBlue,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const TvChapIcon(
                      TvChapIcons.lock,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paiement sécurisé',
                          style: TextStyle(
                            color: _profileNavy,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'L’abonnement sera activé après confirmation effective du prestataire.',
                          style: TextStyle(color: _profileNavy, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      _flowFooterButton(
        label: 'Payer maintenant',
        icon: TvChapIcons.lock,
        onPressed: _selectedPaymentMethod == null
            ? null
            : () {
                widget.onImmersiveSubpageChanged(true);
                setState(() => _page = _ProfilePage.paymentInstructions);
              },
      ),
      _flowFooterButton(
        label: 'Retour',
        icon: TvChapIcons.arrowBack,
        outlined: true,
        onPressed: () => setState(() => _page = _ProfilePage.plans),
      ),
    ],
  );

  Widget _paymentSummaryCard() {
    final plan = _selectedPlan;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _profilePale,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Détails du paiement',
            style: TextStyle(
              color: _profileNavy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: Color(0xFFDDF4E4),
                child: TvChapIcon(TvChapIcons.crown, color: Color(0xFF168B4D)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Forfait sélectionné',
                      style: TextStyle(color: _profileMuted, fontSize: 12),
                    ),
                    Text(
                      '${plan?['name'] ?? 'Forfait'} (${_planDurationShort(plan)})',
                      style: const TextStyle(
                        color: _profileNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${_formatAmount(plan?['price_amount'])} ${_currencyLabel(plan?['currency'])}',
                style: const TextStyle(
                  color: _profileNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _planDurationShort(Map<String, dynamic>? plan) {
    final duration = plan?['duration_seconds'];
    if (duration is! num) return '';
    final seconds = duration.toInt();
    if (seconds < 2 * 24 * 3600) return '${seconds ~/ 3600}h';
    return '${seconds ~/ (24 * 3600)}j';
  }

  String _currencyLabel(dynamic currency) =>
      currency == null || currency == 'XOF' ? 'FCFA' : currency.toString();

  Widget _paymentProviderTile(Map<String, String?> provider) {
    final selected = provider['code'] == _selectedPaymentMethod;
    final asset = provider['asset'];
    return InkWell(
      onTap: () => setState(() => _selectedPaymentMethod = provider['code']),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? _profileBlue : _profileLine,
            width: selected ? 1.4 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D102A55),
              blurRadius: 7,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FA),
                borderRadius: BorderRadius.circular(9),
              ),
              child: asset == null
                  ? const TvChapIcon(
                      TvChapIcons.creditCard,
                      color: _profileBlue,
                      size: 30,
                    )
                  : Image.asset(asset, fit: BoxFit.contain),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider['name'] ?? '',
                    style: const TextStyle(
                      color: _profileNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    provider['subtitle'] ?? '',
                    style: const TextStyle(color: _profileMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            TvChapIcon(
              selected ? TvChapIcons.radioChecked : TvChapIcons.radioOff,
              size: 20,
              color: selected ? _profileBlue : _profileMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentInstructionsPage() {
    final provider = _selectedProvider;
    final asset = provider?['asset'];
    final logo = asset == null
        ? const TvChapIcon(
            TvChapIcons.creditCard,
            color: _profileBlue,
            size: 56,
          )
        : Image.asset(asset, width: 60, height: 60, fit: BoxFit.contain);
    final plan = _selectedPlan;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            children: [
              Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x120C1B37),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(child: logo),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider?['name'] ?? 'Paiement',
                          style: const TextStyle(
                            color: _profileNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Paiement rapide et sécurisé',
                          style: TextStyle(color: _profileNavy, fontSize: 12),
                        ),
                        Text(
                          'via ${provider?['name'] ?? 'ce moyen de paiement'}.',
                          style: const TextStyle(
                            color: _profileNavy,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _profilePale,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Montant à payer',
                      style: TextStyle(color: _profileNavy, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_formatAmount(plan?['price_amount'])} ${_currencyLabel(plan?['currency'])}',
                      style: const TextStyle(
                        color: _profileNavy,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _smallPill(
                      'Forfait : ${plan?['name'] ?? 'TVChap'} (${_planDurationShort(plan)})',
                      TvChapIcons.calendar,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Étapes de paiement',
                style: TextStyle(
                  color: _profileNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _paymentStep(
                '1',
                'Lancez la demande de paiement',
                'Le parcours du prestataire sera ouvert dès que son service sera connecté.',
              ),
              _paymentStep(
                '2',
                'Validez auprès du prestataire',
                'Confirmez le montant dans l’application ou le menu officiel de votre opérateur.',
              ),
              _paymentStep(
                '3',
                'Confirmez le paiement',
                'Ne saisissez jamais votre code PIN Mobile Money dans TVChap.',
              ),
              _paymentStep(
                '4',
                'Attendez la confirmation',
                'L’abonnement sera activé uniquement après confirmation effective.',
                isLast: true,
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF6E4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    TvChapIcon(
                      TvChapIcons.info,
                      color: Color(0xFF9A6A00),
                      size: 21,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Le paiement n’est pas encore relié au prestataire. Aucun prélèvement ne sera effectué depuis cet écran.',
                        style: TextStyle(
                          color: Color(0xFF715000),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
          child: SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => _showMessage(
                'Aucune transaction n’est en attente de vérification.',
              ),
              icon: const TvChapIcon(
                TvChapIcons.refresh,
                color: _profileBlue,
                size: 18,
              ),
              label: const Text('J’ai déjà payé'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _profileBlue,
                side: const BorderSide(color: _profileBlue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => _showMessage(
            'Contactez le support TVChap pour obtenir de l’aide sur votre paiement.',
          ),
          child: const Text('Besoin d’aide ?'),
        ),
      ],
    );
  }

  Widget _paymentStep(
    String number,
    String title,
    String description, {
    bool isLast = false,
  }) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 28,
          child: Column(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: _profileBlue,
                child: Text(
                  number,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: const Color(0xFF9CB7E2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _profileNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(color: _profileMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _smallPill(String text, TvChapIcons icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFE0EAFB),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TvChapIcon(icon, size: 15, color: _profileBlue),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: _profileNavy,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _flowFooterButton({
    required String label,
    required TvChapIcons icon,
    required VoidCallback? onPressed,
    bool outlined = false,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 5),
    child: SizedBox(
      width: double.infinity,
      height: 44,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: onPressed,
              icon: TvChapIcon(icon, color: _profileBlue, size: 19),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: _profileBlue,
                side: const BorderSide(color: _profileLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            )
          : FilledButton.icon(
              onPressed: onPressed,
              icon: TvChapIcon(icon, color: Colors.white, size: 19),
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: _profileBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
    ),
  );

  Widget _subscriptionTile(Map<String, dynamic> item) {
    final plan = item['plan'] is Map
        ? Map<String, dynamic>.from(item['plan'] as Map)
        : const <String, dynamic>{};
    final status = item['status'] as String? ?? 'pending';
    final active = status == 'active';
    final startDate = _formatDate(item['starts_at'] as String?);
    final expiryDate = _formatDate(item['expires_at'] as String?);
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _profileLine),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 21,
            backgroundColor: _profilePale,
            child: TvChapIcon(
              TvChapIcons.calendar,
              color: _profileNavy,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan['name'] as String? ?? 'Abonnement TVChap',
                  style: const TextStyle(
                    color: _profileNavy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$startDate – $expiryDate',
                  style: const TextStyle(color: _profileMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          _statusPill(_localizedStatus(status), active),
        ],
      ),
    );
  }

  Widget _buildPaymentsPage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
    children: _payments.isEmpty
        ? [
            _emptyCard(
              'Aucun paiement',
              'Vos transactions s’afficheront ici.',
              TvChapIcons.creditCard,
            ),
          ]
        : _payments.map(_paymentTile).toList(),
  );

  Widget _paymentTile(Map<String, dynamic> item) {
    final status = item['status'] as String? ?? 'pending';
    final successful = status == 'succeeded';
    final date = _formatDate(item['created_at'] as String?);
    final providerCode = item['provider_code'];
    final provider = _paymentProviders
        .where((candidate) => candidate['code'] == providerCode)
        .firstOrNull;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _profileLine),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6FA),
              borderRadius: BorderRadius.circular(9),
            ),
            child: provider?['asset'] == null
                ? const TvChapIcon(
                    TvChapIcons.creditCard,
                    color: _profileBlue,
                    size: 28,
                  )
                : Image.asset(provider!['asset']!, fit: BoxFit.contain),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['plan_name'] as String? ?? 'Paiement TVChap',
                  style: const TextStyle(
                    color: _profileNavy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$date • ${item['payment_method'] ?? item['provider_code'] ?? ''}',
                  style: const TextStyle(color: _profileMuted, fontSize: 12),
                ),
                Text(
                  '${_formatAmount(item['amount'])} ${item['currency'] ?? 'XOF'}',
                  style: const TextStyle(
                    color: _profileNavy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          _statusPill(_localizedStatus(status), successful),
        ],
      ),
    );
  }

  Widget _buildUsagePage() {
    final totalBytes = _history.fold<int>(
      0,
      (total, item) => total + ((item['data_bytes'] as num?)?.toInt() ?? 0),
    );
    final totalSeconds = _history.fold<int>(
      0,
      (total, item) =>
          total + ((item['duration_seconds'] as num?)?.toInt() ?? 0),
    );
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        _emptyCard(
          'Consommation Internet',
          '${_formatBytes(totalBytes)} utilisés sur ${_history.length} lectures',
          TvChapIcons.barChart,
        ),
        const SizedBox(height: 14),
        _statRow(
          'Temps de visionnage',
          _formatDuration(totalSeconds),
          TvChapIcons.clock,
        ),
        const SizedBox(height: 8),
        _statRow(
          'Historique des lectures',
          '${_history.length} chaînes',
          TvChapIcons.liveTv,
        ),
        const SizedBox(height: 12),
        const Text(
          'Le volume consommé est calculé à partir des données de lecture remontées par le serveur.',
          style: TextStyle(color: _profileMuted, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildNotificationsPage() => RefreshIndicator(
    onRefresh: _loadProfile,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: _notifications.isEmpty
          ? [
              _emptyCard(
                'Aucune notification',
                'Vos notifications TVChap apparaîtront ici.',
                TvChapIcons.bell,
              ),
            ]
          : _notifications.map((item) => _notificationTile(item)).toList(),
    ),
  );

  Widget _notificationTile(Map<String, dynamic> item) {
    final read = item['read_at'] != null;
    return InkWell(
      onTap: read ? null : () => _markNotificationRead(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: read ? Colors.white : const Color(0xFFEAF0FC),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _profileLine),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TvChapIcon(TvChapIcons.bell, color: _profileBlue, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] as String? ?? 'Notification',
                    style: const TextStyle(
                      color: _profileNavy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['body'] as String? ?? '',
                    style: const TextStyle(color: _profileMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatDate(item['created_at'] as String?),
                    style: const TextStyle(color: _profileMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (!read)
              const CircleAvatar(radius: 4, backgroundColor: _profileBlue),
          ],
        ),
      ),
    );
  }

  Future<void> _markNotificationRead(Map<String, dynamic> item) async {
    try {
      await widget.api.patch(
        'users/me/notifications/${item['id']}/read',
        body: const {},
        bearerToken: _token,
      );
      if (!mounted) return;
      setState(() => item['read_at'] = DateTime.now().toIso8601String());
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Widget _buildDevicesPage() => ListView(
    padding: const EdgeInsets.all(16),
    children: _devices.isEmpty
        ? [
            _emptyCard(
              'Aucun appareil connecté',
              'Les appareils seront listés après leur enregistrement auprès de TVChap.',
              TvChapIcons.smartphone,
            ),
          ]
        : _devices.map((device) => _deviceTile(device)).toList(),
  );

  Widget _deviceTile(Map<String, dynamic> item) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _profileLine),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: _profilePale,
          child: TvChapIcon(
            TvChapIcons.smartphone,
            color: _profileNavy,
            size: 20,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _platformName(item['platform'] as String? ?? ''),
                style: const TextStyle(
                  color: _profileNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Dernière activité : ${_formatDate(item['last_seen_at'] as String?)}',
                style: const TextStyle(color: _profileMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        _statusPill(
          item['is_active'] == true ? 'Actif' : 'Inactif',
          item['is_active'] == true,
        ),
      ],
    ),
  );

  Widget _buildSettingsPage() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _menuCard([
        _MenuItem(
          'Modifier mon profil',
          TvChapIcons.user,
          () => _open(_ProfilePage.edit),
        ),
        _MenuItem(
          'Gérer les notifications',
          TvChapIcons.bell,
          () => _open(_ProfilePage.notifications),
        ),
        _MenuItem(
          'Appareils connectés',
          TvChapIcons.smartphone,
          () => _open(_ProfilePage.devices),
        ),
      ]),
      const SizedBox(height: 14),
      _emptyCard(
        'Langue préférée',
        _language == 'fr' ? 'Français' : 'English',
        TvChapIcons.globe,
      ),
    ],
  );

  Widget _sectionHeader(String title, {String? action, VoidCallback? onTap}) =>
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _profileNavy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onTap,
              child: Text(
                action,
                style: const TextStyle(
                  color: _profileBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      );

  Widget _statusPill(String label, bool positive) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: positive ? const Color(0xFFD8F5DF) : const Color(0xFFE8EBF2),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: positive ? const Color(0xFF205D35) : _profileNavy,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _emptyCard(String title, String description, TvChapIcons icon) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _profileLine),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: _profilePale,
              child: TvChapIcon(icon, color: _profileBlue, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _profileNavy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _profileMuted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _statRow(String label, String value, TvChapIcons icon) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _profileLine),
    ),
    child: Row(
      children: [
        TvChapIcon(icon, color: _profileBlue, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _profileNavy,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: _profileNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _errorCard(String message, {required VoidCallback onRetry}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const TvChapIcon(TvChapIcons.cloudOff, color: _profileMuted, size: 36),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _profileMuted),
        ),
        TextButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    ),
  );

  void _open(_ProfilePage page) => setState(() => _page = page);

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return 'Date à confirmer';
    final parsed = DateTime.tryParse(value)?.toLocal();
    if (parsed == null) return 'Date à confirmer';
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  String _formatAmount(dynamic amount) =>
      amount is num ? amount.toInt().toString() : '0';

  String _localizedStatus(String status) => switch (status) {
    'active' || 'succeeded' => 'Réussi',
    'expired' => 'Expiré',
    'cancelled' => 'Annulé',
    'failed' => 'Échoué',
    'refunded' => 'Remboursé',
    _ => 'En attente',
  };

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 Mo';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} Ko';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '$hours h $minutes min';
    return '$minutes min';
  }

  String _platformName(String platform) => switch (platform) {
    'android' => 'Appareil Android',
    'ios' => 'Appareil iOS',
    'web' => 'Navigateur Web',
    _ => 'Appareil TVChap',
  };

  String _countryFlag(String code) => code.length != 2
      ? code.toUpperCase()
      : code
            .toUpperCase()
            .codeUnits
            .map((unit) => String.fromCharCode(0x1F1E6 + unit - 65))
            .join();
}

class _MenuItem {
  const _MenuItem(this.title, this.icon, this.action);

  final String title;
  final TvChapIcons icon;
  final VoidCallback action;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: _profileNavy,
      fontSize: 17,
      fontWeight: FontWeight.w800,
    ),
  );
}
