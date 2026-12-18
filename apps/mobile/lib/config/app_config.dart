/// Application runtime configuration injected via `--dart-define`.
///
/// Examples:
/// - Android emulator: `--dart-define=API_BASE_URL=http://10.0.2.2:3000`
/// - iOS simulator / Web / Desktop: `--dart-define=API_BASE_URL=http://localhost:3000`
/// - Physical device on LAN: `--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:3000`
class AppConfig {
  static const String _rawApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static String get apiBaseUrl => normalizeBaseUrl(_rawApiBaseUrl);

  static String normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'http://localhost:3000';
    }
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }
}
