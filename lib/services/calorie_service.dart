import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/food_result.dart';
import 'api_key_store.dart';

/// Claude Vision API 를 호출해서 음식 사진 → 칼로리 분석 결과로 바꿔주는 서비스.
class CalorieService {
  // 저렴하고 빠른 Haiku 모델. 정확도를 더 높이고 싶으면 'claude-opus-4-8' 로 바꾸세요.
  static const String _model = 'claude-haiku-4-5';
  static const String _endpoint = 'https://api.anthropic.com/v1/messages';

  final ApiKeyStore _apiKeyStore = ApiKeyStore();

  /// 음식 사진(바이트)을 받아 칼로리를 추정해 [FoodResult] 로 돌려줍니다.
  ///
  /// [imageBytes] 사진 데이터, [mediaType] 은 'image/jpeg' 또는 'image/png'.
  Future<FoodResult> analyze(Uint8List imageBytes, String mediaType) async {
    final apiKey = await _apiKeyStore.load();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw Exception(
        'API 키가 설정되지 않았습니다. 오른쪽 위 설정(⚙️)에서 키를 입력해 주세요.',
      );
    }

    final base64Image = base64Encode(imageBytes);

    final requestBody = {
      'model': _model,
      'max_tokens': 1024,
      // 응답을 항상 정해진 JSON 형태로 받기 위한 구조화 출력 설정
      'output_config': {
        'format': {
          'type': 'json_schema',
          'schema': _responseSchema,
        },
      },
      'messages': [
        {
          'role': 'user',
          'content': [
            {
              'type': 'image',
              'source': {
                'type': 'base64',
                'media_type': mediaType,
                'data': base64Image,
              },
            },
            {
              'type': 'text',
              'text': _prompt,
            },
          ],
        },
      ],
    };

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
      body: jsonEncode(requestBody),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'API 오류 (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
      );
    }

    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

    // content 블록 중 첫 text 블록이 우리가 요청한 JSON 문자열입니다.
    final contentBlocks = (decoded['content'] as List?) ?? const [];
    final textBlock = contentBlocks
        .whereType<Map<String, dynamic>>()
        .firstWhere(
          (b) => b['type'] == 'text',
          orElse: () => <String, dynamic>{},
        );

    final jsonText = textBlock['text'] as String?;
    if (jsonText == null || jsonText.isEmpty) {
      throw Exception('분석 결과를 받지 못했습니다. 다시 시도해 주세요.');
    }

    final parsed = jsonDecode(jsonText) as Map<String, dynamic>;
    return FoodResult.fromJson(parsed);
  }

  static const String _prompt = '''
이 사진에 있는 음식을 분석해 주세요. 각 음식의 이름, 1인분 기준 추정량,
추정 칼로리(kcal), 그리고 탄수화물·단백질·지방(각 g)을 알려주고
전체 합계(칼로리 및 영양소)도 계산해 주세요. 모든 텍스트는 한국어로 작성하세요.
사진에 음식이 없으면 foods 는 빈 배열로 두고 note 에 그 이유를 적어주세요.
수치는 정확한 값이 아니라 합리적인 추정치임을 note 에 한 줄로 안내해 주세요.
''';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'object',
    'properties': {
      'foods': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string'},
            'quantity': {'type': 'string'},
            'calories': {'type': 'integer'},
            'carbs': {'type': 'integer'},
            'protein': {'type': 'integer'},
            'fat': {'type': 'integer'},
          },
          'required': [
            'name',
            'quantity',
            'calories',
            'carbs',
            'protein',
            'fat',
          ],
          'additionalProperties': false,
        },
      },
      'total_calories': {'type': 'integer'},
      'total_carbs': {'type': 'integer'},
      'total_protein': {'type': 'integer'},
      'total_fat': {'type': 'integer'},
      'note': {'type': 'string'},
    },
    'required': [
      'foods',
      'total_calories',
      'total_carbs',
      'total_protein',
      'total_fat',
      'note',
    ],
    'additionalProperties': false,
  };
}
