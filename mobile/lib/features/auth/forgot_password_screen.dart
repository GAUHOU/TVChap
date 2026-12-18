import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_icons.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  void _sendLink() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      showAuthMessage(context, 'Saisissez un e-mail ou un numéro valide.');
      return;
    }
    showAuthMessage(
      context,
      'La récupération par e-mail ou SMS sera disponible dès que le service sera configuré.',
    );
  }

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
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuthBackground(image: 'assets/auth/mot_de_passe_oublie.png'),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        constraints.maxHeight * .525,
                        24,
                        12,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text(
                              'Mot de passe oublié ?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF101D36),
                                fontSize: 24,
                                height: 1.15,
                                letterSpacing: -.6,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Entrez votre adresse e-mail ou votre numéro de téléphone. Nous vous enverrons un lien pour réinitialiser votre mot de passe.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF17243C),
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 22),
                            AuthField(
                              controller: _identifier,
                              hint: 'E-mail ou numéro de téléphone',
                              icon: TvChapIcons.mail,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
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
                            const SizedBox(height: 20),
                            AuthPrimaryButton(
                              label: 'Envoyer le lien',
                              icon: TvChapIcons.arrowForward,
                              onPressed: _sendLink,
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: _goBack,
                              child: Text(
                                'Retour à la connexion',
                                style: authLinkStyle(fontSize: 14),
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
