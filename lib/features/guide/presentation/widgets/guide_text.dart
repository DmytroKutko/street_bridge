import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';

/// Guide paragraph; `**words**` in [text] are highlighted.
class GuideText extends StatelessWidget {
  const GuideText(this.text, {this.fontSize = 16, super.key});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // Splitting on the marker leaves the highlighted runs at odd indices.
    final runs = text.split('**');
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, run) in runs.indexed)
            TextSpan(
              text: run,
              style: index.isOdd
                  ? AppTypography.body(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ).copyWith(height: 1.5)
                  : null,
            ),
        ],
      ),
      style: AppTypography.body(fontSize: fontSize).copyWith(height: 1.5),
    );
  }
}
