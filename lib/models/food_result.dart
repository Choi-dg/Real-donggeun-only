int _asInt(dynamic v) {
  if (v is num) return v.round();
  return int.tryParse('$v') ?? 0;
}

/// AI가 분석한 음식 한 항목 (이름 / 추정량 / 칼로리 / 영양소(g))
class FoodItem {
  final String name;
  final String quantity;
  final int calories;
  final int carbs; // 탄수화물(g)
  final int protein; // 단백질(g)
  final int fat; // 지방(g)

  FoodItem({
    required this.name,
    required this.quantity,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      name: (json['name'] ?? '알 수 없는 음식').toString(),
      quantity: (json['quantity'] ?? '').toString(),
      calories: _asInt(json['calories']),
      carbs: _asInt(json['carbs']),
      protein: _asInt(json['protein']),
      fat: _asInt(json['fat']),
    );
  }
}

/// 사진 한 장에 대한 전체 분석 결과
class FoodResult {
  final List<FoodItem> foods;
  final int totalCalories;
  final int totalCarbs;
  final int totalProtein;
  final int totalFat;
  final String note;

  FoodResult({
    required this.foods,
    required this.totalCalories,
    required this.totalCarbs,
    required this.totalProtein,
    required this.totalFat,
    required this.note,
  });

  factory FoodResult.fromJson(Map<String, dynamic> json) {
    final rawFoods = (json['foods'] as List?) ?? const [];
    return FoodResult(
      foods: rawFoods
          .whereType<Map<String, dynamic>>()
          .map(FoodItem.fromJson)
          .toList(),
      totalCalories: _asInt(json['total_calories']),
      totalCarbs: _asInt(json['total_carbs']),
      totalProtein: _asInt(json['total_protein']),
      totalFat: _asInt(json['total_fat']),
      note: (json['note'] ?? '').toString(),
    );
  }
}
