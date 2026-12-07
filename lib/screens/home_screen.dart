import 'dart:async';
import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../services/schedule_service.dart';
import '../services/widget_service.dart';
import '../theme/app_theme.dart';
import '../widgets/daily_timeline.dart';
import '../widgets/now_next_banner.dart';
import '../widgets/plan_bottom_sheet.dart';
import '../widgets/schedule_sheets.dart';
import '../widgets/tarang_common.dart';
import '../widgets/weekly_view.dart';

class HomeScreen extends StatefulWidget {
  final ScheduleService scheduleService;

  const HomeScreen({super.key, required this.scheduleService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const bool _enableTimeSimulator = bool.fromEnvironment('ENABLE_TIME_SIM');

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  String selectedDay = 'จันทร์';
  String? _lastKnownDayKey;
  bool isWeeklyView = false;
  String filterValue = 'all';
  FullScheduleData? data;
  bool isLoading = true;
  bool showSimulator = false;
  bool _needsExactAlarmPermission = false;
  bool _dismissedExactAlarmBanner = false;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _lastKnownDayKey = widget.scheduleService.getActualTodayThaiKey();
    selectedDay = widget.scheduleService.getDefaultViewDayKey();
    WidgetsBinding.instance.addObserver(this);
    widget.scheduleService.addListener(_onServiceChanged);
    _loadData();
    _checkExactAlarmPermission();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || isLoading) return;
      _handleTick();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.scheduleService.removeListener(_onServiceChanged);
    super.dispose();
  }

  Future<void> _handleTick() async {
    final rolledOver = await widget.scheduleService.checkDateRollover();
    if (!mounted) return;
    if (rolledOver) {
      final currentDayKey = widget.scheduleService.getActualTodayThaiKey();
      _lastKnownDayKey = currentDayKey;
      if (currentDayKey != null) {
        selectedDay = currentDayKey;
      }
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    widget.scheduleService.checkDateRollover();
    final currentDayKey = widget.scheduleService.getActualTodayThaiKey();
    if (currentDayKey != _lastKnownDayKey) {
      _lastKnownDayKey = currentDayKey;
      selectedDay = widget.scheduleService.getDefaultViewDayKey();
    }
    _checkExactAlarmPermission();
    widget.scheduleService.fetchRemoteUpdate();
    widget.scheduleService.updateWidget();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _checkExactAlarmPermission() async {
    final canExact = await WidgetService.canScheduleExactAlarms();
    if (mounted && _needsExactAlarmPermission != !canExact) {
      setState(() {
        _needsExactAlarmPermission = !canExact;
      });
    }
  }

  Future<void> _onManualRefresh() async {
    final ok = await widget.scheduleService.fetchRemoteUpdate();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'อัปเดตตารางเรียนล่าสุดแล้ว'
                : 'ไม่สามารถซิงก์ออนไลน์ได้ ใช้ข้อมูลในเครื่อง',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _onServiceChanged() {
    if (!mounted) return;
    setState(() {
      data = widget.scheduleService.scheduleData;
    });
  }

  Future<void> _loadData() async {
    try {
      final result = await widget.scheduleService.loadSchedule();
      if (mounted) {
        setState(() {
          data = widget.scheduleService.scheduleData ?? result;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('HomeScreen _loadData error: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _jumpToToday() {
    setState(() {
      selectedDay = widget.scheduleService.getDefaultViewDayKey();
    });
  }

  void _prevDay() {
    final order = data?.dayOrder ?? TimeEngine.defaultDayOrder;
    final idx = order.indexOf(selectedDay);
    final nextIdx = idx > 0 ? idx - 1 : order.length - 1;
    setState(() {
      selectedDay = order[nextIdx];
    });
  }

  void _nextDay() {
    final order = data?.dayOrder ?? TimeEngine.defaultDayOrder;
    final idx = order.indexOf(selectedDay);
    final nextIdx = idx < order.length - 1 ? idx + 1 : 0;
    setState(() {
      selectedDay = order[nextIdx];
    });
  }

  void _openPlanSelector() {
    if (data == null) return;
    final p = TarangPalette.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: p.bgScrim,
      isScrollControlled: true,
      builder: (_) => PlanBottomSheet(
        plans: data!.bellPlans,
        currentPlanId: widget.scheduleService.resolveActivePlan(data)?.id ??
            widget.scheduleService.selectedPlanId,
        onPlanSelected: (newPlanId) {
          widget.scheduleService.setPlan(newPlanId);
        },
      ),
    );
  }

  void _openFilterSelector() {
    if (data == null) return;
    final p = TarangPalette.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: p.bgScrim,
      isScrollControlled: true,
      builder: (_) => FilterBottomSheet(
        categories: data!.categories,
        currentFilter: filterValue,
        onFilterSelected: (val) {
          setState(() {
            filterValue = val;
          });
        },
      ),
    );
  }

  void _openSubjectDetail(String dayKey, EnrichedPeriodEntry entry) {
    final p = TarangPalette.of(context);
    final dayName = data?.schedule[dayKey]?.name ?? 'วัน$dayKey';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: p.bgScrim,
      isScrollControlled: true,
      builder: (_) => SubjectDetailSheet(dayName: dayName, entry: entry),
    );
  }

  void _setSimTime(int? h, int? m, String label, [String? dayKey]) {
    setState(() {
      widget.scheduleService.setSimulatedTime(h, m, label, dayKey);
      if (dayKey != null) {
        selectedDay = dayKey;
      }
    });
  }

  FilterOption _activeFilterOption() {
    final opts = FilterOption.buildList(data?.categories ?? const []);
    return opts.firstWhere(
      (o) => o.value == filterValue,
      orElse: () => opts.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);

    if (isLoading) {
      return Scaffold(
        backgroundColor: p.bgPrimary,
        body: Center(
          child: CircularProgressIndicator(color: p.accentBlue),
        ),
      );
    }

    if (data == null) {
      return Scaffold(
        backgroundColor: p.bgPrimary,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ไม่สามารถโหลดข้อมูลตารางเรียนได้',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                    });
                    _loadData();
                  },
                  child: const Text('ลองใหม่'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final nowDate = widget.scheduleService.now;
    final weekInfo = widget.scheduleService.getWeekDates(nowDate);
    final plan = widget.scheduleService.resolveActivePlan(data);
    final activeFilterOpt = _activeFilterOption();
    final hasActiveFilter = filterValue != 'all';

    return Scaffold(
      backgroundColor: p.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderBar(context, p, plan, activeFilterOpt, hasActiveFilter),
            if (hasActiveFilter) _buildFilterBanner(p, activeFilterOpt),
            Expanded(
              child: RefreshIndicator(
                color: p.accentBlue,
                onRefresh: _onManualRefresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (showSimulator) _buildSimulatorPanel(p),
                            if (_needsExactAlarmPermission &&
                                !_dismissedExactAlarmBanner)
                              _buildExactAlarmCard(p),
                            if (isWeeklyView)
                              WeeklyView(
                                scheduleService: widget.scheduleService,
                                data: data!,
                                filterValue: filterValue,
                                onSelectDay: (dayKey) {
                                  setState(() {
                                    selectedDay = dayKey;
                                    isWeeklyView = false;
                                  });
                                },
                                onTapEntry: _openSubjectDetail,
                                onJumpToday: _jumpToToday,
                              )
                            else
                              _buildDailyWorkspace(
                                context,
                                p,
                                weekInfo,
                                plan,
                                nowDate,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBar(
    BuildContext context,
    TarangPalette p,
    BellPlan? plan,
    FilterOption activeFilterOpt,
    bool hasActiveFilter,
  ) {
    final effectiveToday = widget.scheduleService.getActualTodayThaiKey();
    final isAtToday = effectiveToday != null && selectedDay == effectiveToday;
    final meta = data?.meta ?? const ScheduleMeta();

    return Container(
      decoration: BoxDecoration(
        color: p.headerBlurBg,
        border: Border(bottom: BorderSide(color: p.borderHairline)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final isCompactFilter = w < 480;
              final isDesktopRow = w >= 1024;
              final isVeryNarrow = w < 420;

              final brandGroup = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AppleCalendarLogo(p: p),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                meta.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: p.accentRedTint,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                meta.classroom,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: p.accentRed,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'เทอม ${meta.term} · ${meta.program}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                            fontFeatures: tabularNumFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final quickActions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeaderPillButton(
                    label: 'วันนี้',
                    textColor: p.accentRed,
                    backgroundColor:
                        isAtToday ? p.accentRedTint : p.bgSecondary,
                    borderColor:
                        isAtToday ? Colors.transparent : p.borderHairline,
                    onTap: _jumpToToday,
                  ),
                  const SizedBox(width: 6),
                  _HeaderIconButton(
                    icon: p.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    tooltip: p.isDark ? 'โหมดสว่าง' : 'โหมดมืด',
                    onTap: () => widget.scheduleService
                        .toggleTheme(Theme.of(context).brightness),
                  ),
                  if (_enableTimeSimulator) ...[
                    const SizedBox(width: 6),
                    _HeaderIconButton(
                      icon: showSimulator
                          ? Icons.timer_rounded
                          : Icons.timer_outlined,
                      tooltip: 'จำลองเวลา',
                      active: showSimulator,
                      onTap: () {
                        setState(() {
                          showSimulator = !showSimulator;
                        });
                      },
                    ),
                  ],
                ],
              );

              final segmentedControl = Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.bgTertiary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.borderHairline, width: 0.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SegmentButton(
                      icon: Icons.view_agenda_outlined,
                      label: 'รายวัน',
                      isActive: !isWeeklyView,
                      compact: isVeryNarrow,
                      onTap: () => setState(() => isWeeklyView = false),
                    ),
                    _SegmentButton(
                      icon: Icons.calendar_view_week_outlined,
                      label: 'สัปดาห์',
                      isActive: isWeeklyView,
                      compact: isVeryNarrow,
                      onTap: () => setState(() => isWeeklyView = true),
                    ),
                  ],
                ),
              );

              final filterActions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeaderPillButton(
                    leadingIcon: Icons.notifications_none_rounded,
                    label: plan?.shortName ?? 'แผน 1 ปกติ',
                    trailingIcon: Icons.keyboard_arrow_down_rounded,
                    compact: isVeryNarrow,
                    onTap: _openPlanSelector,
                  ),
                  const SizedBox(width: 6),
                  if (isCompactFilter)
                    _HeaderIconButton(
                      icon: Icons.filter_list_rounded,
                      tooltip: 'กรองรายวิชา',
                      active: hasActiveFilter,
                      onTap: _openFilterSelector,
                    )
                  else
                    _HeaderPillButton(
                      leadingIcon: Icons.filter_list_rounded,
                      label: activeFilterOpt.shortLabel,
                      trailingIcon: Icons.keyboard_arrow_down_rounded,
                      textColor: hasActiveFilter ? p.accentBlue : p.textPrimary,
                      backgroundColor:
                          hasActiveFilter ? p.accentBlueTint : p.bgSecondary,
                      borderColor:
                          hasActiveFilter ? p.accentBlue : p.borderHairline,
                      onTap: _openFilterSelector,
                    ),
                ],
              );

              if (isDesktopRow) {
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(child: brandGroup),
                      const SizedBox(width: 10),
                      segmentedControl,
                      const SizedBox(width: 10),
                      Flexible(flex: 0, child: filterActions),
                      const SizedBox(width: 8),
                      quickActions,
                    ],
                  ),
                );
              }

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: brandGroup),
                        const SizedBox(width: 8),
                        quickActions,
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: segmentedControl,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: filterActions,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBanner(TarangPalette p, FilterOption activeOpt) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.accentBlueTint,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.borderHairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'กำลังกรอง: ${activeOpt.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: p.accentBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => setState(() => filterValue = 'all'),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      'ล้างตัวกรอง',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.accentBlue,
                      ),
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

  Widget _buildDailyWorkspace(
    BuildContext context,
    TarangPalette p,
    WeekDatesInfo weekInfo,
    BellPlan? plan,
    DateTime nowDate,
  ) {
    final dayState = widget.scheduleService.computeDayState(selectedDay, nowDate);
    final daySchedule = data!.schedule[selectedDay];
    final dayMeta = weekInfo.days.cast<WeekDayInfo?>().firstWhere(
          (d) => d?.key == selectedDay,
          orElse: () => null,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildWeekStrip(p, weekInfo),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 768) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NowNextBanner(
                    dayState: dayState,
                    daySchedule: daySchedule,
                    selectedDayKey: selectedDay,
                    onJumpToday: _jumpToToday,
                  ),
                  const SizedBox(height: 14),
                  if (daySchedule != null)
                    DailyTimeline(
                      dayState: dayState,
                      daySchedule: daySchedule,
                      dayMeta: dayMeta,
                      plan: plan,
                      filterValue: filterValue,
                      onPrevDay: _prevDay,
                      onNextDay: _nextDay,
                      onTapEntry: (entry) =>
                          _openSubjectDetail(selectedDay, entry),
                    ),
                ],
              );
            }

            final sidebarWidth = constraints.maxWidth >= 1024 ? 340.0 : 310.0;
            final gap = constraints.maxWidth >= 1024 ? 22.0 : 18.0;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: sidebarWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NowNextBanner(
                        dayState: dayState,
                        daySchedule: daySchedule,
                        selectedDayKey: selectedDay,
                        onJumpToday: _jumpToToday,
                      ),
                      const SizedBox(height: 12),
                      _buildSidebarProgressCard(p, dayState),
                      const SizedBox(height: 12),
                      _buildSidebarSpecialRoomsCard(p, dayState),
                    ],
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: daySchedule != null
                      ? DailyTimeline(
                          dayState: dayState,
                          daySchedule: daySchedule,
                          dayMeta: dayMeta,
                          plan: plan,
                          filterValue: filterValue,
                          onPrevDay: _prevDay,
                          onNextDay: _nextDay,
                          onTapEntry: (entry) =>
                              _openSubjectDetail(selectedDay, entry),
                        )
                      : const Center(child: Text('ไม่พบข้อมูลตารางเรียน')),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeekStrip(TarangPalette p, WeekDatesInfo weekInfo) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: p.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.borderHairline),
      ),
      child: Row(
        children: [
          for (int i = 0; i < weekInfo.days.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _WeekDayButton(
                dayInfo: weekInfo.days[i],
                isSelected: weekInfo.days[i].key == selectedDay,
                palette: p,
                onTap: () {
                  setState(() {
                    selectedDay = weekInfo.days[i].key;
                  });
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSidebarProgressCard(TarangPalette p, DayState dayState) {
    final String countText;
    final double barFraction;
    if (dayState.dayRelation == DayRelation.today) {
      countText =
          '${dayState.completedPeriods} / ${dayState.totalPeriods} คาบ (${dayState.progressPct}%)';
      barFraction = (dayState.progressPct / 100.0).clamp(0.0, 1.0);
    } else if (dayState.dayRelation == DayRelation.pastDay) {
      countText = 'เรียนครบ 8 / 8 คาบ';
      barFraction = 1.0;
    } else {
      countText = '0 / 8 คาบ (ยังไม่เริ่ม)';
      barFraction = 0.0;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ความคืบหน้าวันนี้',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'สถานะคาบเรียน',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  countText,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                    fontFeatures: tabularNumFeatures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: barFraction,
              minHeight: 4,
              backgroundColor: p.borderHairline,
              valueColor: AlwaysStoppedAnimation<Color>(p.accentBlue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarSpecialRoomsCard(TarangPalette p, DayState dayState) {
    final specials =
        dayState.items.where((entry) => entry.item.isSpecialRoom).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ห้องเรียนพิเศษวันนี้',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          if (specials.isEmpty)
            Text(
              'วันนี้เรียนที่ห้องประจำตลอดวัน',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            )
          else
            Column(
              children: [
                for (int i = 0; i < specials.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  Material(
                    color: p.bgPrimary,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () => _openSubjectDetail(selectedDay, specials[i]),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.borderHairline),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                specials[i].item.name ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SpecialRoomPill(
                              label: specials[i].item.roomShort ??
                                  specials[i].item.room ??
                                  '',
                              fontSize: 11.5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildExactAlarmCard(TarangPalette p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.accentAmberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.borderHairline),
      ),
      child: Row(
        children: [
          Icon(Icons.alarm_on_outlined, size: 18, color: p.accentAmber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'เปิดสิทธิ์ "การปลุกและการเตือน" เพื่อให้วิดเจ็ตนับถอยหลังสดได้แม่นยำ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.accentAmber,
              ),
            ),
          ),
          TextButton(
            onPressed: WidgetService.openExactAlarmSettings,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'ตั้งค่า',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.accentBlue,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 16, color: p.accentAmber),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            tooltip: 'ปิดแจ้งเตือน',
            onPressed: () {
              setState(() {
                _dismissedExactAlarmBanner = true;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSimulatorPanel(TarangPalette p) {
    final simLabel = widget.scheduleService.simulatedLabel ?? 'ตามเวลาจริง';
    final isSimulated = widget.scheduleService.simulatedHour != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.accentAmberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 14, color: p.accentAmber),
                  const SizedBox(width: 6),
                  Text(
                    'โหมดจำลองเวลา: $simLabel',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.accentAmber,
                      fontFeatures: tabularNumFeatures,
                    ),
                  ),
                ],
              ),
              if (isSimulated)
                InkWell(
                  onTap: () => _setSimTime(null, null, 'ตามเวลาจริง'),
                  child: Text(
                    'รีเซ็ตเวลาจริง',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.accentBlue,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SimChip('เวลาจริง', !isSimulated, () => _setSimTime(null, null, 'ตามเวลาจริง')),
                _SimChip('จันทร์ 08:30', simLabel == 'จันทร์ 08:30', () => _setSimTime(8, 30, 'จันทร์ 08:30', 'จันทร์')),
                _SimChip('พักเบรก 10:05', simLabel == 'พักเบรก 10:05', () => _setSimTime(10, 5, 'พักเบรก 10:05', 'จันทร์')),
                _SimChip('คอมฯ 11:00', simLabel == 'คอมฯ 11:00', () => _setSimTime(11, 0, 'คอมฯ 11:00', 'จันทร์')),
                _SimChip('พักเที่ยง 12:15', simLabel == 'พักเที่ยง 12:15', () => _setSimTime(12, 15, 'พักเที่ยง 12:15', 'จันทร์')),
                _SimChip('เลิกเรียน 16:30', simLabel == 'เลิกเรียน 16:30', () => _setSimTime(16, 30, 'เลิกเรียน 16:30', 'จันทร์')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppleCalendarLogo extends StatelessWidget {
  final TarangPalette p;

  const _AppleCalendarLogo({required this.p});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.borderHairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 10,
            width: double.infinity,
            color: const Color(0xFFFF3B30),
            alignment: Alignment.center,
            child: const Text(
              'M.6',
              style: TextStyle(
                fontSize: 6.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: Colors.white,
                height: 1.0,
              ),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                '69',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: Color(0xFF1D1D1F),
                  height: 1.0,
                  fontFeatures: tabularNumFeatures,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPillButton extends StatelessWidget {
  final IconData? leadingIcon;
  final String label;
  final IconData? trailingIcon;
  final Color? textColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool compact;
  final VoidCallback onTap;

  const _HeaderPillButton({
    this.leadingIcon,
    required this.label,
    this.trailingIcon,
    this.textColor,
    this.backgroundColor,
    this.borderColor,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    final fg = textColor ?? p.textPrimary;

    return Material(
      color: backgroundColor ?? p.bgSecondary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor ?? p.borderHairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null && !compact) ...[
                Icon(leadingIcon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11.5 : 13,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 2),
                Icon(trailingIcon, size: 14, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? p.accentBlueTint : p.bgSecondary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? p.accentBlue : p.borderHairline,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 18,
              color: active ? p.accentBlue : p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool compact;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.icon,
    required this.label,
    required this.isActive,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7.5),
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 11),
        decoration: BoxDecoration(
          color: isActive ? p.bgElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(7.5),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.08),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: compact ? 14 : 15,
              color: isActive ? p.textPrimary : p.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? p.textPrimary : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekDayButton extends StatelessWidget {
  final WeekDayInfo dayInfo;
  final bool isSelected;
  final TarangPalette palette;
  final VoidCallback onTap;

  const _WeekDayButton({
    required this.dayInfo,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final isToday = dayInfo.isToday;

    final Color labelColor;
    if (isToday) {
      labelColor = p.accentRed;
    } else if (isSelected) {
      labelColor = p.textPrimary;
    } else {
      labelColor = p.textSecondary;
    }

    final Color numBgColor;
    final Color numTextColor;
    if (isToday && isSelected) {
      numBgColor = p.accentRed;
      numTextColor = Colors.white;
    } else if (isSelected && !isToday) {
      numBgColor = p.textPrimary;
      numTextColor = p.bgPrimary;
    } else if (isToday) {
      numBgColor = Colors.transparent;
      numTextColor = p.accentRed;
    } else {
      numBgColor = Colors.transparent;
      numTextColor = p.textPrimary;
    }

    return Material(
      color: isSelected ? p.bgElevated : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.07),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayInfo.shortTh,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      (isToday || isSelected) ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: numBgColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${dayInfo.dateNum}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: numTextColor,
                    fontFeatures: tabularNumFeatures,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: (isToday && !isSelected)
                      ? p.accentRed
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SimChip(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? p.accentBlue : p.bgPrimary,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? p.accentBlue : p.borderHairline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : p.textPrimary,
              fontFeatures: tabularNumFeatures,
            ),
          ),
        ),
      ),
    );
  }
}
