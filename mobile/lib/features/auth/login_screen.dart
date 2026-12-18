import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_icons.dart';
import '../catalog/catalog_screen.dart';
import 'auth_state.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'registration_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.returnToSubscriptions = false});

  final bool returnToSubscriptions;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _api = ApiClient();
  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      showAuthMessage(
        context,
        'Vérifiez votre e-mail ou téléphone et votre mot de passe.',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final input = _identifier.text.trim();
      final response =
          await _api.post(
                'auth/login',
                body: {
                  if (input.contains('@')) 'email': input,
                  if (!input.contains('@')) 'phone_number': input,
                  'password': _password.text,
                },
              )
              as Map<String, dynamic>;
      final sessionSaved = await AuthState.instance.storeTokens(response);
      final account = response['user'] as Map<String, dynamic>?;
      final phoneNumber = account?['phone_number'] as String?;
      if (!mounted) return;
      if (!sessionSaved) {
        showAuthMessage(
          context,
          'Connexion réussie, mais la session ne pourra pas être conservée après fermeture de l’application.',
        );
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => CatalogScreen(
            phoneNumber: phoneNumber,
            openSubscriptionsOnStart: widget.returnToSubscriptions,
          ),
        ),
        (_) => false,
      );
    } on ApiException catch (error) {
      if (mounted) showAuthMessage(context, error.message);
    } on Object {
      if (mounted) {
        showAuthMessage(context, 'La connexion a échoué. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openRegister() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RegistrationScreen()));

  void _openForgotPassword() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen()));

  Future<void> _continueAsGuest() async {
    await AuthState.instance.clearTokens();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const CatalogScreen()),
      (_) => false,
    );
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
          const AuthBackground(image: 'assets/auth/connexion.png'),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  24,
                  constraints.maxHeight * .335,
                  24,
                  MediaQuery.viewInsetsOf(context).bottom + 12,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Connexion',
                        style: TextStyle(
                          color: Color(0xFF101D36),
                          fontSize: 25,
                          height: 1.12,
                          letterSpacing: -.7,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Accédez à votre compte',
                        style: TextStyle(
                          color: Color(0xFF17243C),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AuthField(
                        controller: _identifier,
                        hint: 'Adresse e-mail ou téléphone',
                        icon: TvChapIcons.user,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Saisissez votre e-mail ou téléphone';
                          }
                          if (text.contains('@') && !text.contains('.')) {
                            return 'Adresse e-mail invalide';
                          }
                          if (!text.contains('@') && text.length < 8) {
                            return 'Numéro de téléphone invalide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      AuthField(
                        controller: _password,
                        hint: 'Mot de passe',
                        icon: TvChapIcons.lock,
                        obscureText: _obscurePassword,
                        onToggleObscure: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: (value) => (value == null || value.isEmpty)
                            ? 'Saisissez votre mot de passe'
                            : null,
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        height: 51,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 26,
                              child: Checkbox(
                                value: true,
                                onChanged: null,
                                activeColor: authBlue,
                                checkColor: Colors.white,
                                side: const BorderSide(color: authBorder),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Expanded(
                              child: Text(
                                'Rester connecté sur cet appareil',
                                style: TextStyle(color: authNavy, fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: _openForgotPassword,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Mot de passe oublié ?',
                                style: authLinkStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      AuthPrimaryButton(
                        label: 'Se connecter',
                        loading: _submitting,
                        onPressed: _submitting ? null : _login,
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Vous n’avez pas de compte ? ',
                              style: TextStyle(
                                color: Color(0xFF101D36),
                                fontSize: 12,
                              ),
                            ),
                            GestureDetector(
                              onTap: _openRegister,
                              child: Text(
                                'Inscrivez-vous',
                                style: authLinkStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: TextButton.icon(
                          onPressed: _continueAsGuest,
                          icon: const TvChapIcon(
                            TvChapIcons.arrowForward,
                            color: authBlue,
                            size: 18,
                          ),
                          label: const Text('Continuer sans compte'),
                          style: TextButton.styleFrom(
                            foregroundColor: authBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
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
