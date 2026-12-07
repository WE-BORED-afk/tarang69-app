class ScheduleMeta {
  final String appName;
  final String classroom;
  final String term;
  final String program;

  const ScheduleMeta({
    this.appName = 'TARANG69',
    this.classroom = 'ม.6/9',
    this.term = '2/2569',
    this.program = 'วิทย์-คณิต',
  });

  factory ScheduleMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ScheduleMeta();
    return ScheduleMeta(
      appName: json['appName']?.toString() ?? 'TARANG69',
      classroom: json['classroom']?.toString() ?? 'ม.6/9',
      term: json['term']?.toString() ?? '2/2569',
      program: json['program']?.toString() ?? 'วิทย์-คณิต',
    );
  }
}

class SubjectCategory {
  final String id;
  final String label;

  const SubjectCategory({
    required this.id,
    required this.label,
  });

  factory SubjectCategory.fromJson(Map<String, dynamic> json) {
    return SubjectCategory(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}

class PeriodItem {
  final String type; // subject, break, activity, free
  final String? category;
  final String? period;
  final int? periodStart;
  final int? periodEnd;
  final String? breakKey;
  final String? code;
  final String? name;
  final String? teacher;
  final String? room;
  final String? roomShort;
  final bool isSpecialRoom;
  final bool isDouble;
  final String? title;
  final String? time;
  final String? icon;
  final String? color;

  PeriodItem({
    required this.type,
    this.category,
    this.period,
    this.periodStart,
    this.periodEnd,
    this.breakKey,
    this.code,
    this.name,
    this.teacher,
    this.room,
    this.roomShort,
    this.isSpecialRoom = false,
    this.isDouble = false,
    this.title,
    this.time,
    this.icon,
    this.color,
  });

  /// Resolves the category token (matching web `app.js` fallback logic).
  String get effectiveCategory {
    if (category != null && category!.isNotEmpty) return category!;
    if (type == 'free') return 'free';
    if (type == 'activity') return 'activity';
    return 'activity';
  }

  factory PeriodItem.fromJson(Map<String, dynamic> json) {
    return PeriodItem(
      type: json['type']?.toString() ?? 'subject',
      category: json['category']?.toString(),
      period: json['period']?.toString(),
      periodStart: (json['periodStart'] as num?)?.toInt(),
      periodEnd: (json['periodEnd'] as num?)?.toInt(),
      breakKey: json['breakKey']?.toString(),
      code: json['code']?.toString(),
      name: json['name']?.toString(),
      teacher: json['teacher']?.toString(),
      room: json['room']?.toString(),
      roomShort: json['roomShort']?.toString(),
      isSpecialRoom: json['isSpecialRoom'] == true,
      isDouble: json['isDouble'] == true,
      title: json['title']?.toString(),
      time: json['time']?.toString(),
      icon: json['icon']?.toString(),
      color: json['color']?.toString(),
    );
  }
}

class DaySchedule {
  final String name;
  final String? short;
  final String en;
  final String? enShort;
  final String colorClass;
  final List<PeriodItem> items;

  DaySchedule({
    required this.name,
    this.short,
    required this.en,
    this.enShort,
    required this.colorClass,
    required this.items,
  });

  factory DaySchedule.fromJson(Map<String, dynamic> json) {
    return DaySchedule(
      name: json['name']?.toString() ?? '',
      short: json['short']?.toString(),
      en: json['en']?.toString() ?? '',
      enShort: json['enShort']?.toString(),
      colorClass: json['colorClass']?.toString() ?? '',
      items: (json['items'] as List<dynamic>? ?? [])
          .map((item) => PeriodItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PeriodTimeInfo {
  final int start;
  final int end;
  final String timeStr;
  final String? title;
  final String? icon;

  PeriodTimeInfo({
    required this.start,
    required this.end,
    required this.timeStr,
    this.title,
    this.icon,
  });

  factory PeriodTimeInfo.fromJson(Map<String, dynamic> json) {
    return PeriodTimeInfo(
      start: (json['start'] as num?)?.toInt() ?? 0,
      end: (json['end'] as num?)?.toInt() ?? 0,
      timeStr: json['timeStr']?.toString() ?? '',
      title: json['title']?.toString(),
      icon: json['icon']?.toString(),
    );
  }
}

class BellPlan {
  final String id;
  final String name;
  final String shortName;
  final String tag;
  final String desc;
  final Map<String, PeriodTimeInfo> periods;

  BellPlan({
    required this.id,
    required this.name,
    required this.shortName,
    this.tag = '',
    required this.desc,
    required this.periods,
  });

  factory BellPlan.fromJson(Map<String, dynamic> json) {
    final periodsMap = <String, PeriodTimeInfo>{};
    if (json['periods'] is Map<String, dynamic>) {
      (json['periods'] as Map<String, dynamic>).forEach((k, v) {
        periodsMap[k] = PeriodTimeInfo.fromJson(v as Map<String, dynamic>);
      });
    }
    return BellPlan(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      shortName: json['shortName']?.toString() ?? '',
      tag: json['tag']?.toString() ?? '',
      desc: json['desc']?.toString() ?? '',
      periods: periodsMap,
    );
  }
}

class FullScheduleData {
  final ScheduleMeta? meta;
  final String updatedAt;
  final List<String> dayOrder;
  final List<SubjectCategory> categories;
  final Map<String, DaySchedule> schedule;
  final Map<String, BellPlan> bellPlans;

  FullScheduleData({
    this.meta,
    required this.updatedAt,
    required this.dayOrder,
    this.categories = const [],
    required this.schedule,
    required this.bellPlans,
  });

  factory FullScheduleData.fromJson(Map<String, dynamic> json) {
    final scheduleMap = <String, DaySchedule>{};
    if (json['schedule'] is Map<String, dynamic>) {
      (json['schedule'] as Map<String, dynamic>).forEach((k, v) {
        scheduleMap[k] = DaySchedule.fromJson(v as Map<String, dynamic>);
      });
    }

    final bellPlansMap = <String, BellPlan>{};
    if (json['bellPlans'] is Map<String, dynamic>) {
      (json['bellPlans'] as Map<String, dynamic>).forEach((k, v) {
        bellPlansMap[k] = BellPlan.fromJson(v as Map<String, dynamic>);
      });
    }

    final categoriesList = (json['categories'] as List<dynamic>? ?? [])
        .map((c) => SubjectCategory.fromJson(c as Map<String, dynamic>))
        .toList();

    return FullScheduleData(
      meta: json['meta'] is Map<String, dynamic>
          ? ScheduleMeta.fromJson(json['meta'] as Map<String, dynamic>)
          : null,
      updatedAt: json['updatedAt']?.toString() ?? '',
      dayOrder: List<String>.from(json['dayOrder'] ?? []),
      categories: categoriesList,
      schedule: scheduleMap,
      bellPlans: bellPlansMap,
    );
  }
}
