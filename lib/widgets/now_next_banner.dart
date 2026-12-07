import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../services/time_engine.dart';
import '../theme/app_theme.dart';
import 'tarang_common.dart';

class NowNextBanner extends StatelessWidget {
  final DayState dayState;
  final DaySchedule? daySchedule;
  final String selectedDayKey;
  final VoidCallback? onJumpToday;

  const NowNextBanner({
    super.key,
    required this.dayState,
    this.daySchedule,
    this.selectedDayKey = 'จันทร์',
    this.onJumpToday,
  });

  @override
  Widget build(BuildContext context) {
    final p = TarangPalette.of(context);
    final nn = dayState.nowNext;

    return switch (nn.status) {
      NowNextStatus.inProgress => _buildInProgress(context, p, nn),
      NowNextStatus.beforeSchool => _buildBeforeSchool(context, p, nn),
      NowNextStatus.afterSchool => _buildAfterSchool(p),
      NowNextStatus.weekend => _buildWeekend(p, nn),
      NowNextStatus.pastDay || NowNextStatus.futureDay => _buildOtherDay(p, nn),
    };
  }

  Widget _buildInProgress(
    BuildContext context,
    TarangPalette p,
    NowNextState nn,
  ) {
    final cur = nn.currentItem;
    final curTime = nn.currentTimeInfo;
    if (cur == null || curTime == null) return _buildAfterSchool(p);

    final isBreak = cur.type == 'break';
    final cat = isBreak ? null : p.category(cur.effectiveCategory);

    final bgColor = cat?.bg ?? p.bgSecondary;
    final borderColor =
        cat != null ? cat.bar.withValues(alpha: 0.24) : p.borderHairline;
    final titleColor = cat?.text ?? p.textPrimary;
    final metaColor =
        cat != null ? cat.text.withValues(alpha: 0.85) : p.textSecondary;
    final dividerColor =
        cat != null ? cat.bar.withValues(alpha: 0.20) : p.borderHairline;
    final badgeBorderColor =
        cat != null ? cat.bar.withValues(alpha: 0.24) : p.borderHairline;

    final title = isBreak
        ? (curTime.title ?? cur.title ?? 'ช่วงพัก')
        : (cur.name ?? cur.title ?? 'คาบเรียน');
    final periodLabel = isBreak
        ? (curTime.title ?? 'ช่วงพัก')
        : 'คาบที่ ${curTime.label}';
    final showRoom = cur.isSpecialRoom && (cur.room?.isNotEmpty ?? false);

    return TintedAccentCard(
      backgroundColor: bgColor,
      borderColor: borderColor,
      leftBarColor: cat?.bar,
      leftBarWidth: 4.0,
      borderRadius: 16.0,
      padding: EdgeInsets.fromLTRB(cat != null ? 18 : 16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TopStatusRow(
            left: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: p.accentRed,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${nn.statusLabel} · $periodLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.accentRed,
                    ),
                  ),
                ),
              ],
            ),
            right: _CountdownBadge(
              text: 'เหลือ ${TimeEngine.formatCountdown(nn.remainingSecs)}',
              borderColor: badgeBorderColor,
              textColor: titleColor,
              bgColor: p.bgPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: titleColor,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                curTime.timeStr,
                style: TextStyle(
                  fontSize: 13,
                  color: metaColor,
                  fontFeatures: tabularNumFeatures,
                ),
              ),
              if (cur.code != null && cur.code!.isNotEmpty && cur.code != '-')
                Text(
                  cur.code!,
                  style: TextStyle(fontSize: 13, color: metaColor),
                ),
              if (cur.teacher != null &&
                  cur.teacher!.isNotEmpty &&
                  cur.teacher != '-')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 13.5, color: metaColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        cur.teacher!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: metaColor),
                      ),
                    ),
                  ],
                ),
              if (showRoom) SpecialRoomPill(label: cur.room!, fontSize: 12),
            ],
          ),
          Container(
            height: 1,
            color: dividerColor,
            margin: const EdgeInsets.symmetric(vertical: 10),
          ),
          _buildNextRow(p, nn, titleColor, metaColor),
        ],
      ),
    );
  }

  Widget _buildNextRow(
    TarangPalette p,
    NowNextState nn,
    Color titleColor,
    Color metaColor,
  ) {
    final nextItem = nn.nextItem;
    final nextTime = nn.nextTimeInfo;
    if (nextItem == null || nextTime == null) {
      return Text(
        'คาบสุดท้ายของวันนี้แล้ว',
        style: TextStyle(fontSize: 13, color: metaColor),
      );
    }

    final nName = nextItem.type == 'break'
        ? (nextTime.title ?? nextItem.title ?? 'ช่วงพัก')
        : (nextItem.name ?? nextItem.title ?? '');
    final nRoom = nextItem.isSpecialRoom
        ? (nextItem.roomShort ?? nextItem.room ?? '')
        : '';

    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'ถัดไป:',
                style: TextStyle(fontSize: 13, color: metaColor),
              ),
              Text(
                nName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                ),
              ),
              if (nRoom.isNotEmpty) SpecialRoomPill(label: nRoom, fontSize: 11.5),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${nextTime.startStr} น.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: metaColor,
            fontFeatures: tabularNumFeatures,
          ),
        ),
      ],
    );
  }

  Widget _buildBeforeSchool(
    BuildContext context,
    TarangPalette p,
    NowNextState nn,
  ) {
    final next = nn.nextItem;
    final nextTime = nn.nextTimeInfo;
    if (next == null || nextTime == null) return _buildAfterSchool(p);

    final isBreak = next.type == 'break';
    final cat = isBreak ? null : p.category(next.effectiveCategory);

    final bgColor = cat?.bg ?? p.bgSecondary;
    final borderColor =
        cat != null ? cat.bar.withValues(alpha: 0.24) : p.borderHairline;
    final titleColor = cat?.text ?? p.textPrimary;
    final metaColor =
        cat != null ? cat.text.withValues(alpha: 0.85) : p.textSecondary;
    final badgeBorderColor =
        cat != null ? cat.bar.withValues(alpha: 0.24) : p.borderHairline;

    final nName = isBreak
        ? (nextTime.title ?? next.title ?? 'ช่วงพัก')
        : (next.name ?? next.title ?? '');
    final headingPrefix =
        nn.statusLabel == 'คาบถัดไป' ? 'คาบถัดไป: ' : 'คาบแรก: ';
    final showRoom = next.isSpecialRoom && (next.room?.isNotEmpty ?? false);

    return TintedAccentCard(
      backgroundColor: bgColor,
      borderColor: borderColor,
      leftBarColor: cat?.bar,
      leftBarWidth: 4.0,
      borderRadius: 16.0,
      padding: EdgeInsets.fromLTRB(cat != null ? 18 : 16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TopStatusRow(
            left: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wb_sunny_outlined, size: 14, color: p.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    nn.statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            right: _CountdownBadge(
              text: 'อีก ${TimeEngine.formatDurationThai(nn.remainingSecs)}',
              borderColor: badgeBorderColor,
              textColor: titleColor,
              bgColor: p.bgPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$headingPrefix$nName',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: titleColor,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'เริ่ม ${nextTime.startStr} น.',
                style: TextStyle(
                  fontSize: 13,
                  color: metaColor,
                  fontFeatures: tabularNumFeatures,
                ),
              ),
              if (next.teacher != null &&
                  next.teacher!.isNotEmpty &&
                  next.teacher != '-')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 13.5, color: metaColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        next.teacher!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: metaColor),
                      ),
                    ),
                  ],
                ),
              if (showRoom) SpecialRoomPill(label: next.room!, fontSize: 12),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAfterSchool(TarangPalette p) {
    return TintedAccentCard(
      backgroundColor: p.bgSecondary,
      borderColor: p.borderHairline,
      borderRadius: 16.0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TopStatusRow(
            left: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 14, color: p.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'สรุปวันนี้',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            right: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: p.bgPrimary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.borderHairline),
              ),
              child: Text(
                '8 / 8 คาบ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                  fontFeatures: tabularNumFeatures,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'หมดคาบเรียนของวันนี้แล้ว',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'พักผ่อนหรือเตรียมตัวสำหรับวันถัดไป',
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekend(TarangPalette p, NowNextState nn) {
    final dayName = daySchedule?.name ?? 'วันจันทร์';
    final firstInfo = (nn.nextItem != null && nn.nextTimeInfo != null)
        ? 'คาบแรก$dayName: ${nn.nextItem!.name ?? ''} (${nn.nextTimeInfo!.startStr} น.)'
        : '';

    return TintedAccentCard(
      backgroundColor: p.bgSecondary,
      borderColor: p.borderHairline,
      borderRadius: 16.0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 14, color: p.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'วันหยุดสุดสัปดาห์',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'วันนี้ไม่มีตารางเรียน',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          if (firstInfo.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              firstInfo,
              style: TextStyle(
                fontSize: 13,
                color: p.textSecondary,
                fontFeatures: tabularNumFeatures,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOtherDay(TarangPalette p, NowNextState nn) {
    final dayTitle = daySchedule?.name ?? selectedDayKey;
    final relText =
        nn.status == NowNextStatus.pastDay ? 'ตารางย้อนหลัง' : 'ตารางล่วงหน้า';
    final firstText = (nn.nextItem != null && nn.nextTimeInfo != null)
        ? 'คาบแรก: ${nn.nextItem!.name ?? ''} · เริ่ม ${nn.nextTimeInfo!.startStr} น.'
        : '';

    return TintedAccentCard(
      backgroundColor: p.bgSecondary,
      borderColor: p.borderHairline,
      borderRadius: 16.0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TopStatusRow(
            left: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 14, color: p.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    relText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            right: onJumpToday != null
                ? InkWell(
                    onTap: onJumpToday,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(
                        'กลับไปวันนี้',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.accentBlue,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 8),
          Text(
            dayTitle,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          if (firstText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              firstText,
              style: TextStyle(
                fontSize: 13,
                color: p.textSecondary,
                fontFeatures: tabularNumFeatures,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopStatusRow extends StatelessWidget {
  final Widget left;
  final Widget right;

  const _TopStatusRow({required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: left),
        const SizedBox(width: 8),
        right,
      ],
    );
  }
}

class _CountdownBadge extends StatelessWidget {
  final String text;
  final Color borderColor;
  final Color textColor;
  final Color bgColor;

  const _CountdownBadge({
    required this.text,
    required this.borderColor,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time_rounded, size: 13, color: textColor),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textColor,
              fontFeatures: tabularNumFeatures,
            ),
          ),
        ],
      ),
    );
  }
}
