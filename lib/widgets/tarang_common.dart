import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Rounded card with optional left accent bar and 1px border (safe with borderRadius).
class TintedAccentCard extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final Color? leftBarColor;
  final double leftBarWidth;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Widget child;

  const TintedAccentCard({
    super.key,
    required this.backgroundColor,
    required this.borderColor,
    this.borderWidth = 1.0,
    this.leftBarColor,
    this.leftBarWidth = 3.0,
    this.borderRadius = 12.0,
    this.padding = EdgeInsets.zero,
    this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final content = Stack(
      children: [
        Padding(
          padding: padding,
          child: child,
        ),
        if (leftBarColor != null)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: leftBarWidth,
            child: ColoredBox(color: leftBarColor!),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: borderColor, width: borderWidth),
              ),
            ),
          ),
        ),
      ],
    );

    return ClipRRect(
      borderRadius: radius,
      child: Material(
        color: backgroundColor,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: content,
              )
            : content,
      ),
    );
  }
}

class SpecialRoomPill extends StatelessWidget {
  final String label;
  final double fontSize;
  final double iconSize;
  final EdgeInsetsGeometry padding;

  const SpecialRoomPill({
    super.key,
    required this.label,
    this.fontSize = 11.0,
    this.iconSize = 11.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.accentAmberBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.location_on_outlined, size: iconSize, color: p.accentAmber),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: p.accentAmber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PeriodNumPill extends StatelessWidget {
  final String label;
  final Color textColor;

  const PeriodNumPill({
    super.key,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: p.periodNumBg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        'คาบ $label',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
          fontFeatures: tabularNumFeatures,
        ),
      ),
    );
  }
}

class LiveCountdownPill extends StatelessWidget {
  final int remainingSecs;
  final String prefix;

  const LiveCountdownPill({
    super.key,
    required this.remainingSecs,
    this.prefix = 'เหลือ ',
  });

  String _format(int totalSecs) {
    final secs = totalSecs < 0 ? 0 : totalSecs;
    final h = secs ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    final s = secs % 60;
    final mStr = m.toString().padLeft(2, '0');
    final sStr = s.toString().padLeft(2, '0');
    if (h > 0) return '$h:$mStr:$sStr';
    return '$mStr:$sStr';
  }

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: p.bgPrimary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$prefix${_format(remainingSecs)}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: p.accentRed,
          fontFeatures: tabularNumFeatures,
        ),
      ),
    );
  }
}
