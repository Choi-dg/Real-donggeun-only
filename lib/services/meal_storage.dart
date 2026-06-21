import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal_record.dart';

/// 식단 기록과 하루 목표 칼로리를 기기에 저장/불러오는 서비스.
/// (shared_preferences 에 JSON 으로 보관 — 별도 서버 없이 동작)
class MealStorage {
  static const String _recordsKey = 'meal_records';
  static const String _goalKey = 'daily_goal';
  static const int defaultGoal = 2000;

  /// 저장된 모든 기록을 최신순으로 반환.
  Future<List<MealRecord>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List;
    final records = decoded
        .whereType<Map<String, dynamic>>()
        .map(MealRecord.fromJson)
        .toList();
    records.sort((a, b) => b.time.compareTo(a.time));
    return records;
  }

  Future<void> add(MealRecord record) async {
    final records = await loadAll();
    records.add(record);
    await _save(records);
  }

  Future<void> delete(String id) async {
    final records = await loadAll();
    records.removeWhere((r) => r.id == id);
    await _save(records);
  }

  Future<void> _save(List<MealRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(records.map((r) => r.toJson()).toList());
    await prefs.setString(_recordsKey, encoded);
  }

  Future<int> loadGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goalKey) ?? defaultGoal;
  }

  Future<void> saveGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, goal);
  }
}
