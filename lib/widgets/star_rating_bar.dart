import 'package:flutter/material.dart';
import 'package:readly/config/app_theme.dart';

/// Interactive 1-5 star rating selector and read-only summary widget.
class StarRatingBar extends StatelessWidget {
  const StarRatingBar({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 28,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (index) {
        final starValue = index + 1;
        final isFilled = starValue <= rating;
        final icon = Icon(
          isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
          color: AppTheme.starGold,
          size: size,
        );
        if (onChanged == null) {
          return icon;
        }
        return Semantics(
          label: '$starValue stars',
          button: true,
          child: InkWell(
            onTap: () => onChanged!(starValue),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: icon,
            ),
          ),
        );
      }),
    );
  }
}
