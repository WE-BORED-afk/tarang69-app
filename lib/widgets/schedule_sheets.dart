import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../services/time_engine.dart';
import '../theme/app_theme.dart';
import 'tarang_common.dart';

class AppleSheetShell extends StatelessWidget {
  final String kicker;
  final String title;
  final String subtitle;
  final String? footnote;
  final Widget child;

  const AppleSheetShell({
    super.key,
    required this.kicker,
    required this.title,
    required this.subtitle,
    this.footnote,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          decoration: BoxDecoration(
            color: p.bgElevated,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(
              top: BorderSide(color: p.borderHairline),
              left: BorderSide(color: p.borderHairline),
              right: BorderSide(color: p.borderHairline),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: p.borderHairline)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kicker,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.accentBlue,
                                  fontFeatures: tabularNumFeatures,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textSecondary,
                                  fontFeatures: tabularNumFeatures,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: p.bgSecondary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  child,
                  if (footnote != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      footnote!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: p.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SubjectDetailSheet extends StatelessWidget {
  final String dayName;
  final EnrichedPeriodEntry entry;

  const SubjectDetailSheet({
    super.key,
    required this.dayName,
    required this.entry,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    final item = entry.item;
    final t = entry.timeInfo;
    final cat = p.category(item.effectiveCategory);
    final codeText = (item.code != null && item.code!.isNotEmpty && item.code != '-')
        ? item.code!
        : 'ไม่มีรหัสวิชา';
    final teacherText =
        (item.teacher != null && item.teacher!.isNotEmpty && item.teacher != '-')
            ? item.teacher!
            : 'ไม่ระบุ';
    final roomText = item.room ?? 'ห้องเรียนปกติ';

    return AppleSheetShell(
      kicker: '$dayName · ${t.periodText}',
      title: item.name ?? '-',
      subtitle: t.timeStr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TintedAccentCard(
            backgroundColor: cat.bg,
            borderColor: Colors.transparent,
            borderWidth: 0,
            leftBarColor: cat.bar,
            leftBarWidth: 4.0,
            borderRadius: 12.0,
            padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  codeText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: cat.text.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.name ?? '-',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: cat.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailCell(
                  label: 'ครูผู้สอน',
                  value: teacherText,
                  isSpecial: false,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailCell(
                  label: 'ห้องเรียน',
                  value: roomText,
                  isSpecial: item.isSpecialRoom,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailCell extends StatelessWidget {
  final String label;
  final String value;
  final bool isSpecial;

  const _DetailCell({
    required this.label,
    required this.value,
    required this.isSpecial,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSpecial ? p.accentAmberBg : p.bgSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSpecial ? Colors.transparent : p.borderHairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isSpecial ? p.accentAmber : p.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isSpecial ? p.accentAmber : p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class FilterOption {
  final String value;
  final String label;
  final String shortLabel;
  final String? catId;

  const FilterOption({
    required this.value,
    required this.label,
    required this.shortLabel,
    this.catId,
  });

  static List<FilterOption> buildList(List<SubjectCategory> categories) {
    return [
      const FilterOption(
        value: 'all',
        label: 'ทั้งหมด (ทุกวิชา)',
        shortLabel: 'กรองวิชา',
      ),
      const FilterOption(
        value: 'special_room',
        label: 'เฉพาะวิชาเดินเรียน (ห้องพิเศษ)',
        shortLabel: 'ห้องพิเศษ',
      ),
      for (final cat in categories)
        FilterOption(
          value: 'category:${cat.id}',
          label: cat.label,
          shortLabel: cat.label,
          catId: cat.id,
        ),
    ];
  }
}

class FilterBottomSheet extends StatelessWidget {
  final List<SubjectCategory> categories;
  final String currentFilter;
  final ValueChanged<String> onFilterSelected;

  const FilterBottomSheet({
    super.key,
    required this.categories,
    required this.currentFilter,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    final options = FilterOption.buildList(categories);

    return AppleSheetShell(
      kicker: 'ตัวกรองรายวิชา',
      title: 'เลือกรายวิชาหรือห้องพิเศษ',
      subtitle: 'ไฮไลท์เฉพาะวิชาหรือกลุ่มสาระที่ต้องการดูในตาราง',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final opt in options) ...[
            Material(
              color: opt.value == currentFilter
                  ? p.accentBlueTint
                  : p.bgSecondary,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () {
                  onFilterSelected(opt.value);
                  Navigator.pop(context);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: opt.value == currentFilter
                          ? p.accentBlue
                          : p.borderHairline,
                    ),
                  ),
                  child: Row(
                    children: [
                      if (opt.catId != null) ...[
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: p.category(opt.catId).bar,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (opt.value == currentFilter) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.check_rounded,
                            size: 18, color: p.accentBlue),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
