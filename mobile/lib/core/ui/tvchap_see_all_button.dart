import 'package:flutter/material.dart';

import 'tvchap_icons.dart';
import 'tvchap_palette.dart';

class TvChapSeeAllButton extends StatelessWidget {
  const TvChapSeeAllButton({
    super.key,
    required this.onPressed,
    this.label = 'Voir tout',
    this.color = TvChapPalette.primary,
  });

  final VoidCallback? onPressed;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
    ),
    iconAlignment: IconAlignment.end,
    icon: TvChapIcon(TvChapIcons.arrowForward, color: color, size: 15),
    label: Text(
      label,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}
