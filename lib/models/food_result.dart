/// AI가 분석한 음식 한 항목 (이름 / 추정량 / 칼로리)
class FoodItem {
  final String name;
  final String quantity;
  final int calories;

  FoodItem({
    required this.name,
    required this.quantity,
    required this.calories,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      name: (json['name'] ?? '알 수 없는 음식').toString(),
      quantity: (json['quantity'] ?? '').toString(),
      calories: (json['calories'] is num)
          ? (json['calories'] as num).round()
          : int.tryParse('${json['calories']}') ?? 0,
    );
  }
}

/// 사진 한 장에 대한 전체 분석 결과
class FoodResult {
  final List<FoodItem> foods;
  final int totalCalories;
  final String note;

  FoodResult({
    required this.foods,
    required this.totalCalories,
    required this.note,
  });

  factory FoodResult.fromJson(Map<String, dynamic> json) {
    final rawFoods = (json['foods'] as List?) ?? const [];
    return FoodResult(
      foods: rawFoods
          .whereType<Map<String, dynamic>>()
          .map(FoodItem.fromJson)
          .toList(),
      totalCalories: (json['total_calories'] is num)
          ? (json['total_calories'] as num).round()
          : int.tryParse('${json['total_calories']}') ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }
}
