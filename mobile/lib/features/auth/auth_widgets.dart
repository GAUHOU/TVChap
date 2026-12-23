import 'package:flutter/material.dart';

import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_palette.dart';

Color get authNavy => TvChapPalette.text;
Color get authBlue => TvChapPalette.primary;
Color get authHint => TvChapPalette.muted;
Color get authBorder => TvChapPalette.outline;

class AuthBackground extends StatelessWidget {
  const AuthBackground({required this.image, super.key});

  final String image;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(image, fit: BoxFit.cover),
        if (TvChapPalette.dark) const ColoredBox(color: Color(0x9907101F)),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned(
                  top: constraints.maxHeight * .235,
                  left: 24,
                  right: 24,
                  child: Text(
                    'La télévision en direct,\npartout avec vous',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TvChapPalette.text,
                      fontSize: 14,
                      height: 1.2,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class AuthBackButton extends StatelessWidget {
  const AuthBackButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TvChapPalette.surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: TvChapIcon(
                  TvChapIcons.arrowBack,
                  color: authNavy,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthField extends StatelessWidget {
  const AuthField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.onToggleObscure,
    this.validator,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.prefixWidget,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final TvChapIcons icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final Widget? prefixWidget;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 49,
    child: TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      style: TextStyle(color: authNavy, fontSize: 15),
      cursorColor: authBlue,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: authHint, fontSize: 14),
        errorStyle: TextStyle(
          color: Colors.transparent,
          fontSize: 0,
          height: 0,
        ),
        prefixIcon: prefixWidget == null
            ? SizedBox(
                width: 48,
                height: 49,
                child: Center(
                  child: TvChapIcon(icon, color: authNavy, size: 20),
                ),
              )
            : SizedBox(
                height: 49,
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: prefixWidget,
                ),
              ),
        prefixIconConstraints: prefixWidget == null
            ? const BoxConstraints(minWidth: 48, maxWidth: 48, minHeight: 49)
            : const BoxConstraints(minWidth: 0, maxWidth: 158, minHeight: 49),
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
                onPressed: onToggleObscure,
                color: authHint,
                iconSize: 20,
                padding: EdgeInsets.zero,
                icon: TvChapIcon(
                  obscureText ? TvChapIcons.eyeOff : TvChapIcons.eye,
                  color: authHint,
                  size: 20,
                ),
              ),
        filled: true,
        fillColor: TvChapPalette.field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: authBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: authBorder, width: 1.1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: authBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: authBorder, width: 1.1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: authBlue, width: 1.4),
        ),
      ),
    ),
  );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon = TvChapIcons.arrowForward,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final TvChapIcons icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    width: double.infinity,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF183D77), Color(0xFF102B56)],
        ),
        borderRadius: BorderRadius.circular(13),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: loading
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 10),
                  TvChapIcon(icon, color: Colors.white, size: 20),
                ],
              ),
      ),
    ),
  );
}

TextStyle authLinkStyle({double fontSize = 14}) => TextStyle(
  color: TvChapPalette.primary,
  decoration: TextDecoration.underline,
  decorationColor: TvChapPalette.primary,
  fontSize: fontSize,
  fontWeight: FontWeight.w700,
);

void showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: authNavy,
      ),
    );
}
