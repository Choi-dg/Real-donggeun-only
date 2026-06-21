import 'package:shared_preferences/shared_preferences.dart';

/// Anthropic API 키를 기기에 저장/불러오는 서비스.
///
/// 앱 안에서 키를 입력받아 보관하므로, 소스코드(secrets.dart)에 키를 넣지 않아도 됩니다.
/// 덕분에 GitHub Actions 자동 빌드(APK)도 키 없이 빌드되고, 설치 후 앱에서 키를 입력합니다.
///
/// 참고: shared_preferences 는 평문 저장입니다. 개인용 앱에는 충분하지만,
/// 더 강한 보안이 필요하면 flutter_secure_storage 로 교체할 수 있습니다.
class ApiKeyStore {
  static const String _key = 'anthropic_api_key';

  Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  Future<void> save(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.trim());
  }

  Future<bool> hasKey() async {
    final value = await load();
    return value != null && value.trim().isNotEmpty;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
