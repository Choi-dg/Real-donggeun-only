/// 저장된 식단 기록 한 건 (한 번의 사진 분석 결과를 보관).
class MealRecord {
  final String id;
  final DateTime time;
  final int totalCalories;
  final List<String> foodNames;

  MealRecord({
    required this.id,
    required this.time,
    required this.totalCalories,
    required this.foodNames,
  });

  /// 음식 이름들을 "김치찌개, 공기밥" 처럼 한 줄로.
  String get summary =>
      foodNames.isEmpty ? '음식' : foodNames.join(', ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'totalCalories': totalCalories,
        'foodNames': foodNames,
      };

  factory MealRecord.fromJson(Map<String, dynamic> json) {
    return MealRecord(
      id: json['id'].toString(),
      time: DateTime.tryParse('${json['time']}') ?? DateTime.now(),
      totalCalories: (json['totalCalories'] is num)
          ? (json['totalCalories'] as num).round()
          : int.tryParse('${json['totalCalories']}') ?? 0,
      foodNames: ((json['foodNames'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
