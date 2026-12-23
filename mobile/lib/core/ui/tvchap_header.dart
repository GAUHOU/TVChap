import 'package:flutter/material.dart';

import 'tvchap_icons.dart';

const _headerNavy = Color(0xFF102A55);

/// TVChap's fixed brand header used by the main mobile tabs.
class TvChapHeader extends StatelessWidget {
  const TvChapHeader({
    this.title,
    this.center,
    required this.onNotifications,
    this.onSearch,
    super.key,
  });

  final String? title;
  final Widget? center;
  final VoidCallback onNotifications;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final navy = dark ? const Color(0xFFF4F7FF) : _headerNavy;
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SizedBox(
        height: 48,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sideReservation = (constraints.maxWidth * .3)
                .clamp(88.0, 106.0)
                .toDouble();
            final actionsWidth = 40.0 * (1 + (onSearch == null ? 0 : 1));
            final titleReservation = sideReservation > actionsWidth + 6
                ? sideReservation
                : actionsWidth + 6;
            final logoWidth = sideReservation - 6;
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: SizedBox(
                    width: logoWidth,
                    child: Image.asset(
                      dark
                          ? 'assets/brand/tvchap-logo-white.png'
                          : 'assets/brand/tvchap-logo.png',
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onSearch != null)
                        _HeaderAction(
                          tooltip: 'Rechercher',
                          icon: TvChapIcons.search,
                          onPressed: onSearch!,
                        ),
                      _HeaderAction(
                        tooltip: 'Notifications',
                        icon: TvChapIcons.bell,
                        onPressed: onNotifications,
                      ),
                    ],
                  ),
                ),
                if (center != null)
                  Positioned(
                    left: logoWidth + 2,
                    right: actionsWidth + 2,
                    top: 0,
                    bottom: 0,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: center,
                    ),
                  )
                else if (title != null)
                  Positioned(
                    left: titleReservation,
                    right: titleReservation,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          title!,
                          maxLines: 1,
                          style: TextStyle(
                            color: navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final TvChapIcons icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFF4F7FF)
        : _headerNavy;
    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        alignment: Alignment.center,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        icon: TvChapIcon(icon, color: color, size: 22),
      ),
    );
  }
}
