import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../services/time_engine.dart';
import '../theme/app_theme.dart';
import 'tarang_common.dart';

class DailyTimeline extends StatelessWidget {
  static const double pxPerMin = 1.65;
  static const double topPad = 10.0;
  static const double gutterWidth = 54.0;

  final DayState dayState;
  final DaySchedule daySchedule;
  final WeekDayInfo? dayMeta;
  final BellPlan? plan;
  final String filterValue;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;
  final void Function(EnrichedPeriodEntry entry) onTapEntry;

  const DailyTimeline({
    super.key,
    required this.dayState,
    required this.daySchedule,
    this.dayMeta,
    this.plan,
    this.filterValue = 'all',
    required this.onPrevDay,
    required this.onNextDay,
    required this.onTapEntry,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    final bounds = dayState.dayBounds;
    final totalHeight =
        (bounds.totalMins * pxPerMin).roundToDouble() + topPad + 14.0;
    final hasFilter = filterValue != 'all';

    final titleText = dayMeta != null
        ? '${daySchedule.name} · ${dayMeta!.dateNum} ${dayMeta!.monthShortTh}'
        : daySchedule.name;
    final subText = '${daySchedule.en} · ${plan?.shortName ?? ''}';

    final tickMap = <int, String>{};
    for (final entry in dayState.items) {
      tickMap.putIfAbsent(entry.timeInfo.start, () => entry.timeInfo.startStr);
      tickMap.putIfAbsent(entry.timeInfo.end, () => entry.timeInfo.endStr);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveGutter =
            constraints.maxWidth < 340 ? 44.0 : gutterWidth;

        return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -250) {
          onNextDay();
        } else if (v > 250) {
          onPrevDay();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: p.bgPrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.borderHairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // Card Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.bgSecondary,
                border: Border(bottom: BorderSide(color: p.borderHairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                            letterSpacing: -0.2,
                            fontFeatures: tabularNumFeatures,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _NavArrowButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'วันก่อนหน้า',
                        onTap: onPrevDay,
                      ),
                      const SizedBox(width: 4),
                      _NavArrowButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'วันถัดไป',
                        onTap: onNextDay,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Proportional Timeline Canvas
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 12, 16),
              child: SizedBox(
                height: totalHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Grid hairlines + Gutter time labels
                    for (final tick in tickMap.entries) ...[
                      Positioned(
                        left: effectiveGutter,
                        right: 0,
                        top: topPad +
                            ((tick.key - bounds.startMin) * pxPerMin)
                                .roundToDouble(),
                        child: Container(height: 1, color: p.borderHairline),
                      ),
                      Positioned(
                        left: 0,
                        width: effectiveGutter,
                        top: math.max(
                          0.0,
                          topPad +
                              ((tick.key - bounds.startMin) * pxPerMin)
                                  .roundToDouble() -
                              7.5,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            tick.value,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: p.textTertiary,
                              fontFeatures: tabularNumFeatures,
                            ),
                          ),
                        ),
                      ),
                    ],

                    // 2. Break & Subject blocks
                    for (final entry in dayState.items)
                      _buildEntryBlock(
                        context,
                        p,
                        entry,
                        bounds,
                        hasFilter,
                        effectiveGutter,
                      ),

                    // 3. Red Current-Time Line (only on today within school bounds)
                    if (dayState.currentTimeOffsetPct != null)
                      _buildNowLine(p, bounds, effectiveGutter),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildEntryBlock(
    BuildContext context,
    TarangPalette p,
    EnrichedPeriodEntry entry,
    DayBounds bounds,
    bool hasFilter,
    double effectiveGutter,
  ) {
    final item = entry.item;
    final t = entry.timeInfo;
    final topPx =
        topPad + ((t.start - bounds.startMin) * pxPerMin).roundToDouble() + 2;
    final heightPx =
        math.max(28.0, ((t.end - t.start) * pxPerMin).roundToDouble() - 4);
    final isMatch = TimeEngine.matchesFilter(item, filterValue);
    final isCompleted = entry.status == PeriodEntryStatus.completed;
    final isActive = entry.status == PeriodEntryStatus.inProgress;

    final double opacity;
    if (hasFilter && !isMatch) {
      opacity = 0.2;
    } else if (isCompleted) {
      opacity = 0.55;
    } else {
      opacity = 1.0;
    }

    if (item.type == 'break') {
      final isLunch = item.breakKey == 'lunch' ||
          (item.title?.contains('กลางวัน') ?? false) ||
          (item.title?.contains('อาหาร') ?? false);
      final bgColor = isActive ? p.accentRedTint : p.bgSecondary;
      final borderColor = isActive ? p.accentRed : p.borderStrong;
      final textColor = isActive ? p.textPrimary : p.textSecondary;

      return Positioned(
        left: effectiveGutter + 2,
        right: 0,
        top: topPx,
        height: heightPx,
        child: Opacity(
          opacity: opacity,
          child: CustomPaint(
            painter: isActive
                ? null
                : _DashedBorderPainter(color: borderColor, radius: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(6),
                border: isActive ? Border.all(color: p.accentRed) : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        Icon(
                          isLunch
                              ? Icons.restaurant_outlined
                              : Icons.coffee_outlined,
                          size: 13.5,
                          color: textColor,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            t.title ?? item.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isActive)
                    LiveCountdownPill(remainingSecs: entry.remainingSecs)
                  else
                    Flexible(
                      flex: 2,
                      child: Text(
                        t.timeStr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: textColor,
                          fontFeatures: tabularNumFeatures,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final cat = p.category(item.effectiveCategory);
    final isHighlighted = hasFilter && isMatch;
    final showRing = isActive || isHighlighted;
    final showRoom = item.isSpecialRoom && (item.room?.isNotEmpty ?? false);
    final teacherOrCode = [
      if (item.code != null && item.code!.isNotEmpty && item.code != '-')
        item.code!,
      if (item.teacher != null &&
          item.teacher!.isNotEmpty &&
          item.teacher != '-')
        item.teacher!,
    ].join(' · ');
    final subLine =
        teacherOrCode.isNotEmpty ? teacherOrCode : (item.room ?? '');

    return Positioned(
      left: effectiveGutter + 2,
      right: 0,
      top: topPx,
      height: heightPx,
      child: Opacity(
        opacity: opacity,
        child: TintedAccentCard(
          backgroundColor: cat.bg,
          borderColor: showRing ? cat.bar : Colors.transparent,
          borderWidth: showRing ? 1.5 : 0.0,
          leftBarColor: cat.bar,
          leftBarWidth: 3.0,
          borderRadius: 8.0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          onTap: () => onTapEntry(entry),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: PeriodNumPill(
                              label: t.label, textColor: cat.text),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          flex: 2,
                          child: Text(
                            item.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: cat.text,
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isActive)
                    LiveCountdownPill(remainingSecs: entry.remainingSecs)
                  else
                    Text(
                      '${t.startStr}–${t.endStr}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: cat.text.withValues(alpha: 0.85),
                        fontFeatures: tabularNumFeatures,
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      subLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: cat.text.withValues(alpha: 0.88),
                      ),
                    ),
                  ),
                  if (showRoom) ...[
                    const SizedBox(width: 6),
                    SpecialRoomPill(
                      label: item.roomShort ?? item.room!,
                      fontSize: 11,
                      iconSize: 11,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNowLine(
      TarangPalette p, DayBounds bounds, double effectiveGutter) {
    final exactMins =
        dayState.currentTotalMins + dayState.currentSeconds / 60.0;
    final topPx =
        topPad + ((exactMins - bounds.startMin) * pxPerMin).roundToDouble();
    final timeBadge =
        TimeEngine.formatMinutesColon(dayState.currentTotalMins);

    return Positioned(
      left: 0,
      right: 0,
      top: topPx - 9,
      height: 18,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: effectiveGutter - 4,
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: p.accentRed,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                timeBadge,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFeatures: tabularNumFeatures,
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(-3, 0),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: p.accentRed,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Container(height: 1.5, color: p.accentRed),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavArrowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _NavArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: p.bgPrimary,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.borderHairline),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: p.textPrimary),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 4.0;
    const dashSpace = 3.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
