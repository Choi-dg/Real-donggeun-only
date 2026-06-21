import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/food_result.dart';
import '../models/meal_record.dart';
import '../services/api_key_store.dart';
import '../services/calorie_service.dart';
import '../services/meal_storage.dart';
import 'api_key_screen.dart';

class HomeScreen extends StatefulWidget {
  /// 기록을 저장했을 때 부모(메인 화면)에 알리는 콜백.
  final VoidCallback? onMealSaved;

  const HomeScreen({super.key, this.onMealSaved});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final CalorieService _service = CalorieService();
  final MealStorage _storage = MealStorage();
  final ApiKeyStore _apiKeyStore = ApiKeyStore();

  Uint8List? _imageBytes;
  FoodResult? _result;
  bool _loading = false;
  String? _error;
  bool _hasKey = true;
  MealType _selectedMeal = MealType.guessFromTime(DateTime.now());

  @override
  void initState() {
    super.initState();
    _refreshKeyStatus();
  }

  Future<void> _refreshKeyStatus() async {
    final hasKey = await _apiKeyStore.hasKey();
    if (!mounted) return;
    setState(() => _hasKey = hasKey);
  }

  Future<void> _openApiKeyScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ApiKeyScreen()),
    );
    await _refreshKeyStatus();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final mediaType =
          picked.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _imageBytes = bytes;
        _result = null;
        _error = null;
        _loading = true;
      });

      final result = await _service.analyze(bytes, mediaType);
      if (!mounted) return;
      setState(() {
        _result = result;
        _selectedMeal = MealType.guessFromTime(DateTime.now());
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveResult(FoodResult result) async {
    final record = MealRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      time: DateTime.now(),
      totalCalories: result.totalCalories,
      carbs: result.totalCarbs,
      protein: result.totalProtein,
      fat: result.totalFat,
      foodNames: result.foods.map((f) => f.name).toList(),
      mealType: _selectedMeal,
    );
    await _storage.add(record);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('오늘 식단에 저장했어요')),
    );
    widget.onMealSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🍱 칼로리 스냅'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _openApiKeyScreen,
            icon: const Icon(Icons.settings),
            tooltip: 'API 키 설정',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_hasKey) _buildKeyPrompt(),
            _buildImagePreview(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _loading ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('사진 찍기'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('갤러리'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_loading) _buildLoading(),
            if (_error != null) _buildError(_error!),
            if (_result != null) _buildResult(_result!),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyPrompt() {
    return Card(
      color: Colors.amber.shade50,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: const Icon(Icons.key, color: Colors.amber),
        title: const Text('API 키를 먼저 설정해 주세요'),
        subtitle: const Text('분석 기능을 쓰려면 키 입력이 필요해요'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _openApiKeyScreen,
      ),
    );
  }

  Widget _buildImagePreview() {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: _imageBytes == null
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.restaurant, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('음식 사진을 찍거나 골라주세요',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
            : Image.memory(_imageBytes!, fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('AI가 칼로리를 계산하고 있어요...'),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Widget _macroPill(String label, int grams, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: color)),
            const SizedBox(height: 2),
            Text(
              '${grams}g',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(FoodResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text('총 추정 칼로리'),
                const SizedBox(height: 4),
                Text(
                  '${result.totalCalories} kcal',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _macroPill('탄수화물', result.totalCarbs, Colors.amber),
            const SizedBox(width: 8),
            _macroPill('단백질', result.totalProtein, Colors.redAccent),
            const SizedBox(width: 8),
            _macroPill('지방', result.totalFat, Colors.lightBlue),
          ],
        ),
        const SizedBox(height: 8),
        ...result.foods.map(
          (f) => Card(
            child: ListTile(
              leading: const Icon(Icons.lunch_dining),
              title: Text(f.name),
              subtitle: Text(
                '${f.quantity}  ·  탄 ${f.carbs}g · 단 ${f.protein}g · 지 ${f.fat}g',
              ),
              trailing: Text(
                '${f.calories} kcal',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
        if (result.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'ⓘ ${result.note}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
        const SizedBox(height: 16),
        if (result.foods.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Text('끼니 선택',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: MealType.values.map((meal) {
              return ChoiceChip(
                label: Text('${meal.emoji} ${meal.label}'),
                selected: _selectedMeal == meal,
                onSelected: (_) => setState(() => _selectedMeal = meal),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => _saveResult(result),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('오늘 식단에 기록 저장'),
          ),
        ],
      ],
    );
  }
}
