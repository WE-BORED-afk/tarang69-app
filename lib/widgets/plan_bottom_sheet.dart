import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../theme/app_theme.dart';
import 'schedule_sheets.dart';

class PlanBottomSheet extends StatelessWidget {
  final Map<String, BellPlan> plans;
  final String currentPlanId;
  final Function(String) onPlanSelected;

  const PlanBottomSheet({
    super.key,
    required this.plans,
    required this.currentPlanId,
    required this.onPlanSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);

    return AppleSheetShell(
      kicker: 'ตารางเวลาเรียน',
      title: 'เลือกแผนเวลาเรียน',
      subtitle: 'เวลาคาบเรียนจะอัปเดตทั้งมุมมองรายวันและรายสัปดาห์',
      footnote: 'ระบบจะรีเซ็ตกลับเป็นแผนที่ 1 (ปกติ) อัตโนมัติเมื่อขึ้นวันใหม่',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final plan in plans.values) ...[
            _PlanOptionRow(
              plan: plan,
              isSelected: plan.id == currentPlanId,
              palette: p,
              onTap: () {
                onPlanSelected(plan.id);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PlanOptionRow extends StatelessWidget {
  final BellPlan plan;
  final bool isSelected;
  final TarangPalette palette;
  final VoidCallback onTap;

  const _PlanOptionRow({
    required this.plan,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: isSelected ? p.accentBlueTint : p.bgSecondary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? p.accentBlue : p.borderHairline,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      plan.desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                        fontFeatures: tabularNumFeatures,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (plan.tag.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.bgPrimary,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.borderHairline),
                      ),
                      child: Text(
                        plan.tag,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_rounded, size: 18, color: p.accentBlue),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
