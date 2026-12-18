import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_icons.dart';
import '../catalog/catalog_screen.dart';
import 'auth_state.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _api = ApiClient();
  String _phoneCountryFlag = '🇨🇮';
  String _phoneCountryCode = '225';
  String _phoneCountryIso = 'CI';
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    final validationMessage = _firstValidationMessage();
    if (validationMessage != null) {
      _formKey.currentState!.validate();
      showAuthMessage(context, validationMessage);
      return;
    }
    if (!_acceptedTerms) {
      showAuthMessage(
        context,
        'Veuillez accepter les conditions d’utilisation.',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final phoneInput = _phone.text.trim().replaceAll(RegExp(r'[\s().-]'), '');
      final internationalPhone = phoneInput.startsWith('+')
          ? phoneInput
          : phoneInput.startsWith('00')
          ? '+${phoneInput.substring(2)}'
          : '+$_phoneCountryCode$phoneInput';
      final response =
          await _api.post(
                'auth/signup',
                body: {
                  'display_name': _name.text.trim(),
                  'phone_number': internationalPhone,
                  'email': _email.text.trim(),
                  'password': _password.text,
                },
              )
              as Map<String, dynamic>;
      await AuthState.instance.storeTokens(response);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => CatalogScreen(
            preferredPhoneCountryIso: _phoneCountryIso,
            phoneNumber: internationalPhone,
          ),
        ),
        (_) => false,
      );
    } on ApiException catch (error) {
      if (mounted) showAuthMessage(context, error.message);
    } on Object {
      if (mounted) {
        showAuthMessage(context, 'La création du compte a échoué. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _firstValidationMessage() {
    if (_name.text.trim().isEmpty) {
      return 'Saisissez votre nom complet.';
    }
    final phoneDigits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (phoneDigits.length < 8) {
      return 'Le numéro de téléphone doit comporter au moins 8 chiffres.';
    }
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Saisissez une adresse e-mail valide.';
    }
    if (_password.text.length < 5) {
      return 'Le mot de passe doit contenir au moins 5 caractères.';
    }
    return null;
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  void _choosePhoneCountry() {
    FocusScope.of(context).unfocus();
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      favorite: const ['CI'],
      header: const Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Text(
          'Choisir un pays',
          style: TextStyle(
            color: authNavy,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      countryListTheme: CountryListThemeData(
        flagSize: 25,
        backgroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, color: authNavy),
        bottomSheetHeight: MediaQuery.sizeOf(context).height * .72,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
        inputDecoration: InputDecoration(
          hintText: 'Rechercher un pays',
          prefixIcon: const SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: TvChapIcon(TvChapIcons.search, color: authNavy, size: 19),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
      onSelect: (country) {
        setState(() {
          _phoneCountryFlag = country.flagEmoji;
          _phoneCountryCode = country.phoneCode;
          _phoneCountryIso = country.countryCode;
        });
      },
    );
  }

  Widget _phoneCountryPrefix() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(width: 12),
      const TvChapIcon(TvChapIcons.phone, color: authNavy, size: 19),
      const SizedBox(width: 7),
      InkWell(
        onTap: _choosePhoneCountry,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_phoneCountryFlag, style: const TextStyle(fontSize: 17)),
              const SizedBox(width: 4),
              Text(
                '+$_phoneCountryCode',
                style: const TextStyle(
                  color: authNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const TvChapIcon(
                TvChapIcons.chevronDown,
                color: authHint,
                size: 16,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    ],
  );

  void _goBack() {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: tvchapPrimary,
      systemNavigationBarColor: tvchapPrimary,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuthBackground(image: 'assets/auth/inscription.png'),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        24,
                        constraints.maxHeight * .32,
                        24,
                        MediaQuery.viewInsetsOf(context).bottom + 12,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Inscription',
                              style: TextStyle(
                                color: Color(0xFF101D36),
                                fontSize: 25,
                                height: 1.1,
                                letterSpacing: -.65,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Créez votre compte en quelques étapes',
                              style: TextStyle(
                                color: Color(0xFF17243C),
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 17),
                            AuthField(
                              controller: _name,
                              hint: 'Nom complet',
                              icon: TvChapIcons.user,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              validator: (value) => _required(
                                value,
                                'Saisissez votre nom complet',
                              ),
                            ),
                            const SizedBox(height: 10),
                            AuthField(
                              controller: _phone,
                              hint: 'Numéro de téléphone',
                              icon: TvChapIcons.phone,
                              prefixWidget: _phoneCountryPrefix(),
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              validator: (value) =>
                                  (value == null || value.trim().length < 8)
                                  ? 'Numéro de téléphone invalide'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            AuthField(
                              controller: _email,
                              hint: 'Adresse e-mail',
                              icon: TvChapIcons.mail,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty || !email.contains('@')) {
                                  return 'Adresse e-mail invalide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            AuthField(
                              controller: _password,
                              hint: 'Mot de passe',
                              icon: TvChapIcons.lock,
                              obscureText: _obscurePassword,
                              onToggleObscure: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              textInputAction: TextInputAction.next,
                              validator: (value) =>
                                  (value == null || value.length < 5)
                                  ? 'Utilisez au moins 5 caractères'
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 26,
                                  child: Checkbox(
                                    value: _acceptedTerms,
                                    onChanged: (value) => setState(
                                      () => _acceptedTerms = value ?? false,
                                    ),
                                    activeColor: authBlue,
                                    checkColor: Colors.white,
                                    side: const BorderSide(
                                      color: authNavy,
                                      width: 1.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Wrap(
                                      children: [
                                        const Text(
                                          'J’accepte les ',
                                          style: TextStyle(
                                            color: Color(0xFF101D36),
                                            fontSize: 12,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => showAuthMessage(
                                            context,
                                            'Les conditions d’utilisation seront bientôt disponibles.',
                                          ),
                                          child: Text(
                                            'Conditions d’utilisation',
                                            style: authLinkStyle(fontSize: 12),
                                          ),
                                        ),
                                        const Text(
                                          ' et la ',
                                          style: TextStyle(
                                            color: Color(0xFF101D36),
                                            fontSize: 12,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => showAuthMessage(
                                            context,
                                            'La politique de confidentialité sera bientôt disponible.',
                                          ),
                                          child: Text(
                                            'Politique de confidentialité',
                                            style: authLinkStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            AuthPrimaryButton(
                              label: 'S’inscrire',
                              loading: _submitting,
                              onPressed: _submitting ? null : _register,
                            ),
                            const SizedBox(height: 23),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  const Text(
                                    'Déjà un compte ? ',
                                    style: TextStyle(
                                      color: Color(0xFF101D36),
                                      fontSize: 12,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _goBack,
                                    child: Text(
                                      'Se connecter',
                                      style: authLinkStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: constraints.maxHeight * .095,
                    left: 20,
                    child: AuthBackButton(onPressed: _goBack),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
