import 'package:flutter/material.dart';

import '../models/meal_record.dart';
import '../services/meal_storage.dart';

/// 최근 7일 칼로리 통계 화면 (외부 차트 라이브러리 없이 직접 그림).
class StatsScreen extends StatefulWidget {
  final Listenable refresh;

  const StatsScreen({super.key, required this.refresh});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final MealStorage _storage = MealStorage();

  List<MealRecord> _records = [];
  int _goal = MealStorage.defaultGoal;
  bool _loading = true;

  static const List<String> _weekdayKo = ['월', '화', '수', '목', '금', '토', '일'];

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final records = await _storage.loadAll();
    final goal = await _storage.loadGoal();
    if (!mounted) return;
    setState(() {
      _records = records;
      _goal = goal;
      _loading = false;
    });
  }

  /// 오늘 포함 최근 7일의 (날짜, 그날 총 칼로리) 목록. 과거 → 현재 순.
  List<({DateTime day, int total})> _last7Days() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final total = _records
          .where((r) =>
              r.time.year == day.year &&
              r.time.month == day.month &&
              r.time.day == day.day)
          .fold(0, (sum, r) => sum + r.totalCalories);
      return (day: day, total: total);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📊 최근 7일 통계'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummary(),
                  const SizedBox(height: 24),
                  _buildChartCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildSummary() {
    final days = _last7Days();
    final recordedDays = days.where((d) => d.total > 0).toList();
    final weekTotal = days.fold(0, (sum, d) => sum + d.total);
    final avg = recordedDays.isEmpty
        ? 0
        : (weekTotal / recordedDays.length).round();

    return Row(
      children: [
        Expanded(
          child: _statCard('7일 합계', '$weekTotal kcal'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard('하루 평균', '$avg kcal'),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard() {
    final days = _last7Days();
    // 막대 높이 기준값: 7일 중 최댓값과 목표 칼로리 중 큰 값.
    final maxTotal = days.fold(0, (m, d) => d.total > m ? d.total : m);
    final maxVal = (maxTotal > _goal ? maxTotal : _goal).toDouble();
    const chartHeight = 160.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('일별 섭취 칼로리',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('점선 = 목표 $_goal kcal',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            SizedBox(
              height: chartHeight + 28,
              child: Stack(
                children: [
                  // 목표선 (점선 느낌의 가는 선)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28 + chartHeight * (_goal / maxVal),
                    child: Container(
                      height: 1,
                      color: Colors.orange.withOpacity(0.6),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: days.map((d) {
                      final ratio = maxVal == 0 ? 0.0 : d.total / maxVal;
                      final over = d.total > _goal;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              d.total > 0 ? '${d.total}' : '',
                              style: const TextStyle(fontSize: 10),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              height: chartHeight * ratio,
                              decoration: BoxDecoration(
                                color: over
                                    ? Colors.redAccent
                                    : Theme.of(context).colorScheme.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _weekdayKo[d.day.weekday - 1],
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
