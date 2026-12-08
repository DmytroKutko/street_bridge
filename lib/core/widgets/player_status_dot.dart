import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';

/// Availability status rendered as a glowing semantic dot.
enum StatusDotKind { online, busy, warning, offline }

/// Small circular glowing status indicator matching the Penpot availability dots.
class PlayerStatusDot extends StatelessWidget {
  const PlayerStatusDot({required this.kind, this.size = 10, super.key});

  final StatusDotKind kind;
  final double size;

  Color get _color => switch (kind) {
    StatusDotKind.online => AppColors.statusOnline,
    StatusDotKind.busy => AppColors.statusError,
    StatusDotKind.warning => AppColors.statusWarning,
    StatusDotKind.offline => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: kind == StatusDotKind.offline
            ? null
            : [
                BoxShadow(
                  color: color.withValues(alpha: 0.6),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
      ),
      child: SizedBox(width: size, height: size),
    );
  }
}
