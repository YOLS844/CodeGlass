import 'dart:convert';

/// Konfigurasi server AI (API enrai). Key tertanam di aplikasi, tidak ada input key di UI.
/// Bisa ditimpa saat build: flutter build apk --dart-define=ENRAI_API_KEY=sk-enrai-...
class AppConfig {
  static const baseUrl = String.fromEnvironment('ENRAI_BASE_URL', defaultValue: 'https://enrai.web.id/v1');
  static const apiKey = String.fromEnvironment(
    'ENRAI_API_KEY',
    defaultValue: 'sk-enrai-m86e7J5bA3eUsxCCAmBkBPNq5hZX8XdDpmzcHqWx',
  );

  /// Base64 hanya obfuscation, bukan enkripsi. Token di APK tetap dapat diekstrak.
  /// Untuk produksi, gunakan backend proxy dan cabut token lama jika pernah terekspos.
  static final githubToken = _githubTokenFromBuildOrEncodedDefault;
  static const _githubTokenFromEnvironment = String.fromEnvironment('CODEGLASS_GITHUB_TOKEN');
  static const _githubTokenBase64 = 'Z2hwX3RUMFg5WW51YlNzMjFFdVpQcGRvWEhkSFpHYU9jTDRRR2xlYQ==';
  static String get _githubTokenFromBuildOrEncodedDefault =>
      _githubTokenFromEnvironment.isNotEmpty
          ? _githubTokenFromEnvironment
          : utf8.decode(base64.decode(_githubTokenBase64));
  static const githubUsername = String.fromEnvironment('CODEGLASS_GITHUB_USERNAME', defaultValue: 'GupongShop');
  static const githubRepository = String.fromEnvironment('CODEGLASS_GITHUB_REPOSITORY', defaultValue: 'GupongShop/Woreks');

  /// Model cadangan bila daftar dari server belum bisa dimuat.
  static const fallbackModels = ['Chatgpt', 'Deepseek', 'GLM'];
  static const defaultModel = 'Chatgpt';
}
