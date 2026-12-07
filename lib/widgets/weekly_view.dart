import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../services/schedule_service.dart';
import '../theme/app_theme.dart';
import 'now_next_banner.dart';
import 'tarang_common.dart';

class WeeklyView extends StatelessWidget {
  static const double pxPerMin = 1.45;
  static const double topPad = 12.0;
  static const double gutterWidth = 58.0;

  final ScheduleService scheduleService;
  final FullScheduleData data;
  final String filterValue;
  final void Function(String dayKey) onSelectDay;
  final void Function(String dayKey, EnrichedPeriodEntry entry) onTapEntry;
  final VoidCallback onJumpToday;

  const WeeklyView({
    super.key,
    required this.scheduleService,
    required this.data,
    required this.filterValue,
    required this.onSelectDay,
    required this.onTapEntry,
    required this.onJumpToday,
  });

  @override
  Widget build(BuildContext context) {
    final nowDate = scheduleService.now;
    final weekInfo = scheduleService.getWeekDates(nowDate);
    final effectiveToday = scheduleService.getActualTodayThaiKey();
    final summaryDayKey = effectiveToday ?? 'จันทร์';
    final summaryDayState =
        scheduleService.computeDayState(summaryDayKey, nowDate);
    final plan = scheduleService.resolveActivePlan(data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NowNextBanner(
          dayState: summaryDayState,
          daySchedule: data.schedule[summaryDayKey],
          selectedDayKey: summaryDayKey,
          onJumpToday: onJumpToday,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 768) {
              return _buildMobileAgenda(context, weekInfo, nowDate);
            }
            return _buildDesktopTimeGrid(context, weekInfo, plan, nowDate);
          },
        ),
      ],
    );
  }

  Widget _buildMobileAgenda(
    BuildContext context,
    WeekDatesInfo weekInfo,
    DateTime nowDate,
  ) {
    final p = TarangPalette.of(context);
    final hasFilter = filterValue != 'all';

    return Column(
      children: [
        for (int i = 0; i < weekInfo.days.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildMobileAgendaDay(
            context,
            p,
            weekInfo.days[i],
            scheduleService.computeDayState(weekInfo.days[i].key, nowDate),
            hasFilter,
          ),
        ],
      ],
    );
  }

  Widget _buildMobileAgendaDay(
    BuildContext context,
    TarangPalette p,
    WeekDayInfo dayInfo,
    DayState dayState,
    bool hasFilter,
  ) {
    final nonBreaks = dayState.items
        .where((entry) => entry.item.type != 'break')
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: p.bgPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.borderHairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => onSelectDay(dayInfo.key),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.bgSecondary,
                border: Border(bottom: BorderSide(color: p.borderHairline)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dayInfo.fullTh,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: dayInfo.isToday ? p.accentRed : p.textPrimary,
                    ),
                  ),
                  Text(
                    '${dayInfo.dateNum} ${dayInfo.monthShortTh}${dayInfo.isToday ? ' · วันนี้' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: dayInfo.isToday ? p.accentRed : p.textSecondary,
                      fontFeatures: tabularNumFeatures,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                for (int i = 0; i < nonBreaks.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _buildMobileAgendaRow(p, dayInfo.key, nonBreaks[i], hasFilter),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileAgendaRow(
    TarangPalette p,
    String dayKey,
    EnrichedPeriodEntry entry,
    bool hasFilter,
  ) {
    final item = entry.item;
    final t = entry.timeInfo;
    final cat = p.category(item.effectiveCategory);
    final isMatch = TimeEngine.matchesFilter(item, filterValue);
    final isCompleted = entry.status == PeriodEntryStatus.completed;
    final isActive = entry.status == PeriodEntryStatus.inProgress;
    final isHighlighted = hasFilter && isMatch;

    final double opacity;
    if (hasFilter && !isMatch) {
      opacity = 0.2;
    } else if (isCompleted) {
      opacity = 0.55;
    } else {
      opacity = 1.0;
    }

    final subParts = [
      if (item.teacher != null &&
          item.teacher!.isNotEmpty &&
          item.teacher != '-')
        item.teacher!,
      if (item.code != null && item.code!.isNotEmpty && item.code != '-')
        item.code!,
    ].join(' · ');

    final showRoom = item.isSpecialRoom && (item.room?.isNotEmpty ?? false);

    return Opacity(
      opacity: opacity,
      child: TintedAccentCard(
        backgroundColor: cat.bg,
        borderColor: (isActive || isHighlighted) ? cat.bar : Colors.transparent,
        borderWidth: (isActive || isHighlighted) ? 1.5 : 0.0,
        leftBarColor: cat.bar,
        leftBarWidth: 3.0,
        borderRadius: 8.0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        onTap: () => onTapEntry(dayKey, entry),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PeriodNumPill(label: t.label, textColor: cat.text),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: cat.text,
                            decoration:
                                isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (subParts.isNotEmpty || showRoom) ...[
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (subParts.isNotEmpty)
                          Text(
                            subParts,
                            style: TextStyle(
                              fontSize: 12,
                              color: cat.text.withValues(alpha: 0.85),
                            ),
                          ),
                        if (showRoom)
                          SpecialRoomPill(
                            label: item.roomShort ?? item.room!,
                            fontSize: 11,
                            iconSize: 11,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (isActive)
              LiveCountdownPill(remainingSecs: entry.remainingSecs)
            else
              Text(
                '${t.startStr}–${t.endStr}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cat.text.withValues(alpha: 0.88),
                  fontFeatures: tabularNumFeatures,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopTimeGrid(
    BuildContext context,
    WeekDatesInfo weekInfo,
    BellPlan? plan,
    DateTime nowDate,
  ) {
    final p = TarangPalette.of(context);
    final bounds = scheduleService.getDayBounds(plan);
    final totalHeight =
        (bounds.totalMins * pxPerMin).roundToDouble() + topPad + 14.0;
    final periods = plan?.periods ?? const <String, PeriodTimeInfo>{};
    final hasFilter = filterValue != 'all';

    // Boundary ticks from active plan
    final tickMap = <int, String>{};
    for (final pt in periods.values) {
      final parts = pt.timeStr.split(' - ');
      final sLabel = parts.isNotEmpty && parts[0].trim().isNotEmpty
          ? parts[0].trim()
          : TimeEngine.formatMinutesHHMM(pt.start);
      final eLabel = parts.length > 1
          ? parts[1].replaceAll(RegExp(r'\s*น\.?$'), '').trim()
          : TimeEngine.formatMinutesHHMM(pt.end);
      tickMap.putIfAbsent(pt.start, () => sLabel);
      tickMap.putIfAbsent(pt.end, () => eLabel);
    }

    final dayStates = [
      for (final d in weekInfo.days)
        scheduleService.computeDayState(d.key, nowDate),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.bgPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.borderHairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header Row
          Container(
            decoration: BoxDecoration(
              color: p.bgSecondary,
              border: Border(bottom: BorderSide(color: p.borderHairline)),
            ),
            child: Row(
              children: [
                Container(
                  width: gutterWidth,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: p.borderHairline)),
                  ),
                  child: Text(
                    'เวลา',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.textTertiary,
                    ),
                  ),
                ),
                for (int i = 0; i < weekInfo.days.length; i++)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 8),
                      decoration: BoxDecoration(
                        border: i < weekInfo.days.length - 1
                            ? Border(
                                right: BorderSide(color: p.borderHairline),
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              weekInfo.days[i].fullTh,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: weekInfo.days[i].isToday
                                    ? p.accentRed
                                    : p.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            constraints: const BoxConstraints(minWidth: 24),
                            height: 24,
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: weekInfo.days[i].isToday
                                  ? p.accentRed
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${weekInfo.days[i].dateNum}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: weekInfo.days[i].isToday
                                    ? Colors.white
                                    : p.textPrimary,
                                fontFeatures: tabularNumFeatures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Body
          SizedBox(
            height: totalHeight,
            child: Row(
              children: [
                // Time Gutter
                Container(
                  width: gutterWidth,
                  decoration: BoxDecoration(
                    color: p.bgPrimary,
                    border: Border(right: BorderSide(color: p.borderHairline)),
                  ),
                  child: Stack(
                    children: [
                      for (final tick in tickMap.entries)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: math.max(
                            0.0,
                            topPad +
                                ((tick.key - bounds.startMin) * pxPerMin)
                                    .roundToDouble() -
                                7.0,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              tick.value,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: p.textTertiary,
                                fontFeatures: tabularNumFeatures,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 5 Day Columns + Spanning Break Bands
                Expanded(
                  child: Stack(
                    children: [
                      Row(
                        children: [
                          for (int colIdx = 0;
                              colIdx < weekInfo.days.length;
                              colIdx++)
                            Expanded(
                              child: _buildGridColumn(
                                p,
                                weekInfo.days[colIdx],
                                dayStates[colIdx],
                                bounds,
                                tickMap.keys,
                                hasFilter,
                                isLast: colIdx == weekInfo.days.length - 1,
                              ),
                            ),
                        ],
                      ),

                      // Spanning break1 & lunch bands
                      for (final bkKey in ['break1', 'lunch'])
                        if (periods[bkKey] != null)
                          _buildSpanningBreakBand(
                            p,
                            bkKey,
                            periods[bkKey]!,
                            bounds,
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridColumn(
    TarangPalette p,
    WeekDayInfo dayInfo,
    DayState dState,
    DayBounds bounds,
    Iterable<int> tickMinutes,
    bool hasFilter, {
    required bool isLast,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: dayInfo.isToday ? p.todayColumnBg : Colors.transparent,
        border: isLast
            ? null
            : Border(right: BorderSide(color: p.borderHairline)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final minVal in tickMinutes)
            Positioned(
              left: 0,
              right: 0,
              top: topPad + ((minVal - bounds.startMin) * pxPerMin).roundToDouble(),
              child: Container(height: 1, color: p.borderHairline),
            ),
          for (final entry in dState.items)
            if (entry.item.type != 'break')
              _buildGridEventBlock(p, dayInfo.key, entry, bounds, hasFilter),
          if (dayInfo.isToday && dState.currentTimeOffsetPct != null)
            _buildColNowLine(p, dState, bounds),
        ],
      ),
    );
  }

  Widget _buildGridEventBlock(
    TarangPalette p,
    String dayKey,
    EnrichedPeriodEntry entry,
    DayBounds bounds,
    bool hasFilter,
  ) {
    final item = entry.item;
    final t = entry.timeInfo;
    final topPx =
        topPad + ((t.start - bounds.startMin) * pxPerMin).roundToDouble() + 2;
    final heightPx =
        math.max(46.0, ((t.end - t.start) * pxPerMin).roundToDouble() - 4);
    final cat = p.category(item.effectiveCategory);
    final isMatch = TimeEngine.matchesFilter(item, filterValue);
    final isActive = entry.status == PeriodEntryStatus.inProgress;
    final isHighlighted = hasFilter && isMatch;

    final double opacity = (hasFilter && !isMatch) ? 0.18 : 1.0;
    final subLine = (item.teacher != null &&
            item.teacher!.isNotEmpty &&
            item.teacher != '-')
        ? item.teacher!
        : ((item.code != null && item.code != '-') ? item.code! : '');
    final showRoom = item.isSpecialRoom && (item.room?.isNotEmpty ?? false);

    return Positioned(
      left: 3,
      right: 3,
      top: topPx,
      height: heightPx,
      child: Opacity(
        opacity: opacity,
        child: TintedAccentCard(
          backgroundColor: cat.bg,
          borderColor: (isActive || isHighlighted) ? cat.bar : Colors.transparent,
          borderWidth: (isActive || isHighlighted) ? 1.5 : 0.0,
          leftBarColor: cat.bar,
          leftBarWidth: 3.0,
          borderRadius: 7.0,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          onTap: () => onTapEntry(dayKey, entry),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name ?? '',
                      maxLines: (showRoom && heightPx < 76) ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: cat.text,
                      ),
                    ),
                    if (subLine.isNotEmpty)
                      Text(
                        subLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: cat.text.withValues(alpha: 0.84),
                        ),
                      ),
                  ],
                ),
              ),
              if (showRoom)
                SpecialRoomPill(
                  label: item.roomShort ?? item.room!,
                  fontSize: 10.5,
                  iconSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpanningBreakBand(
    TarangPalette p,
    String bkKey,
    PeriodTimeInfo br,
    DayBounds bounds,
  ) {
    final topPx =
        topPad + ((br.start - bounds.startMin) * pxPerMin).roundToDouble();
    final heightPx =
        math.max(24.0, ((br.end - br.start) * pxPerMin).roundToDouble());
    final isLunch = bkKey == 'lunch';

    return Positioned(
      left: 0,
      right: 0,
      top: topPx,
      height: heightPx,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: p.bgSecondary,
            border: Border.symmetric(
              horizontal: BorderSide(color: p.borderStrong),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLunch ? Icons.restaurant_outlined : Icons.coffee_outlined,
                size: 13,
                color: p.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${br.title ?? ''} (${br.timeStr})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textSecondary,
                    fontFeatures: tabularNumFeatures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColNowLine(
    TarangPalette p,
    DayState dState,
    DayBounds bounds,
  ) {
    final exactMins = dState.currentTotalMins + dState.currentSeconds / 60.0;
    final nowTop =
        topPad + ((exactMins - bounds.startMin) * pxPerMin).roundToDouble();

    return Positioned(
      left: 0,
      right: 0,
      top: nowTop - 3.5,
      height: 7,
      child: IgnorePointer(
        child: Row(
          children: [
            Transform.translate(
              offset: const Offset(-3.5, 0),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: p.accentRed,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(child: Container(height: 1.5, color: p.accentRed)),
          ],
        ),
      ),
    );
  }
}
