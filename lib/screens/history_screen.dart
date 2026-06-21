import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/meal_record.dart';
import '../services/meal_storage.dart';

class HistoryScreen extends StatefulWidget {
  /// 값이 바뀌면 기록을 다시 불러옵니다 (홈에서 저장했을 때 갱신용).
  final Listenable refresh;

  const HistoryScreen({super.key, required this.refresh});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final MealStorage _storage = MealStorage();

  List<MealRecord> _records = [];
  int _goal = MealStorage.defaultGoal;
  bool _loading = true;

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

  bool _isToday(DateTime t) {
    final now = DateTime.now();
    return t.year == now.year && t.month == now.month && t.day == now.day;
  }

  int get _todayTotal => _records
      .where((r) => _isToday(r.time))
      .fold(0, (sum, r) => sum + r.totalCalories);

  Future<void> _editGoal() async {
    final controller = TextEditingController(text: '$_goal');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('하루 목표 칼로리'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: 'kcal'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, int.tryParse(controller.text.trim())),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    if (result != null && result > 0) {
      await _storage.saveGoal(result);
      await _reload();
    }
  }

  Future<void> _delete(MealRecord record) async {
    await _storage.delete(record.id);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📒 식단 기록'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _editGoal,
            icon: const Icon(Icons.flag_outlined),
            tooltip: '목표 설정',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildTodayCard(),
                  const SizedBox(height: 16),
                  if (_records.isEmpty)
                    _buildEmpty()
                  else
                    ..._records.map(_buildRecordTile),
                ],
              ),
            ),
    );
  }

  Widget _buildTodayCard() {
    final ratio = _goal == 0 ? 0.0 : (_todayTotal / _goal).clamp(0.0, 1.0);
    final remaining = _goal - _todayTotal;
    final over = remaining < 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('오늘 섭취',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '$_todayTotal / $_goal kcal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 12,
                color: over ? Colors.redAccent : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              over
                  ? '목표보다 ${-remaining} kcal 초과했어요'
                  : '목표까지 $remaining kcal 남았어요',
              style: TextStyle(
                color: over ? Colors.redAccent : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Icon(Icons.history, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text('아직 저장된 기록이 없어요',
              style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          Text('사진을 분석하고 "기록 저장"을 눌러보세요',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        ],
      ),
    );
  }

  bool _hasMacros(MealRecord record) =>
      record.carbs > 0 || record.protein > 0 || record.fat > 0;

  Widget _buildRecordTile(MealRecord record) {
    final timeLabel = DateFormat('M월 d일  HH:mm').format(record.time);
    return Dismissible(
      key: ValueKey(record.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.redAccent,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _delete(record),
      child: Card(
        child: ListTile(
          isThreeLine: _hasMacros(record),
          leading: Text(
            record.mealType.emoji,
            style: const TextStyle(fontSize: 24),
          ),
          title: Text(record.summary),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${record.mealType.label} · $timeLabel'),
              if (_hasMacros(record))
                Text(
                  '탄 ${record.carbs}g · 단 ${record.protein}g · 지 ${record.fat}g',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
            ],
          ),
          trailing: Text(
            '${record.totalCalories} kcal',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
