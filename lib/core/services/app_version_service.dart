import 'package:package_info_plus/package_info_plus.dart';

/// Сервис для управления версией приложения
/// Версия определяется из pubspec.yaml и кэшируется
class AppVersionService {
  static String? _cachedVersion;
  static String? _cachedBuildNumber;
  static bool _initialized = false;

  /// Получить версию приложения (кэшированная)
  /// Формат: "6.5.9+11"
  static Future<String> getVersion() async {
    if (_cachedVersion != null) {
      return _cachedVersion!;
    }

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _cachedVersion = packageInfo.version;
      _cachedBuildNumber = packageInfo.buildNumber;
      _initialized = true;
      return _cachedVersion!;
    } catch (e) {
      // Fallback версия если не удалось получить
      return '6.5.9+11';
    }
  }

  /// Получить только версию без build number
  /// Формат: "6.5.9"
  static Future<String> getVersionOnly() async {
    final version = await getVersion();
    return version.split('+').first;
  }

  /// Получить build number
  /// Формат: "11"
  static Future<String> getBuildNumber() async {
    if (_cachedBuildNumber != null) {
      return _cachedBuildNumber!;
    }

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _cachedBuildNumber = packageInfo.buildNumber;
      return _cachedBuildNumber!;
    } catch (e) {
      return '11';
    }
  }

  /// Получить User-Agent строку
  /// Формат: "MVP/6.5.9+11"
  static Future<String> getUserAgentVersion() async {
    final version = await getVersion();
    return 'MVP/$version';
  }

  /// Получить кэшированную версию (синхронно, если инициализирована)
  static String? getCachedVersion() => _cachedVersion;

  /// Проверить, инициализирована ли версия
  static bool isInitialized() => _initialized;

  /// Инициализировать версию при запуске приложения
  static Future<void> initialize() async {
    if (_initialized) return;
    await getVersion();
  }
}
