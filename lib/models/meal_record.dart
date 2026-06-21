/// 끼니 구분.
enum MealType {
  breakfast('아침', '🌅'),
  lunch('점심', '☀️'),
  dinner('저녁', '🌙'),
  snack('간식', '🍪');

  const MealType(this.label, this.emoji);
  final String label;
  final String emoji;

  /// 현재 시각으로 끼니를 추정 (저장 시 기본값으로 사용).
  static MealType guessFromTime(DateTime t) {
    final h = t.hour;
    if (h < 11) return MealType.breakfast;
    if (h < 16) return MealType.lunch;
    if (h < 21) return MealType.dinner;
    return MealType.snack;
  }

  static MealType fromName(String? name) {
    return MealType.values.firstWhere(
      (m) => m.name == name,
      orElse: () => MealType.snack,
    );
  }
}

/// 저장된 식단 기록 한 건 (한 번의 사진 분석 결과를 보관).
class MealRecord {
  final String id;
  final DateTime time;
  final int totalCalories;
  final List<String> foodNames;
  final MealType mealType;

  MealRecord({
    required this.id,
    required this.time,
    required this.totalCalories,
    required this.foodNames,
    required this.mealType,
  });

  /// 음식 이름들을 "김치찌개, 공기밥" 처럼 한 줄로.
  String get summary => foodNames.isEmpty ? '음식' : foodNames.join(', ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'totalCalories': totalCalories,
        'foodNames': foodNames,
        'mealType': mealType.name,
      };

  factory MealRecord.fromJson(Map<String, dynamic> json) {
    final time = DateTime.tryParse('${json['time']}') ?? DateTime.now();
    return MealRecord(
      id: json['id'].toString(),
      time: time,
      totalCalories: (json['totalCalories'] is num)
          ? (json['totalCalories'] as num).round()
          : int.tryParse('${json['totalCalories']}') ?? 0,
      foodNames: ((json['foodNames'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      // 예전 기록(끼니 정보 없음)은 시간 기준으로 추정.
      mealType: json['mealType'] != null
          ? MealType.fromName('${json['mealType']}')
          : MealType.guessFromTime(time),
    );
  }
}
