import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import '../utils/logger.dart';
import 'app_version_service.dart';

/// Сервис для генерации User-Agent строки
class UserAgentService {
  static const String appName = 'MVP';

  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Генерирует User-Agent строку для текущего устройства
  /// Формат: MVP/6.5.9+11 (Platform; DeviceType; DeviceName)
  static Future<String> getUserAgent() async {
    try {
      String platform = _getPlatform();
      String deviceType = await _getDeviceType();
      String deviceName = await _getDeviceName();

      // Получаем версию из AppVersionService
      final version = await AppVersionService.getVersion();
      final userAgent = '$appName/$version ($platform; $deviceType; $deviceName)';

      AppLogger.d('📱 Generated User-Agent: $userAgent', 'UserAgent');
      return userAgent;
    } catch (e) {
      AppLogger.w('⚠️ Failed to generate User-Agent: $e', 'UserAgent');
      // Fallback User-Agent
      final version = AppVersionService.getCachedVersion() ?? '6.5.9+11';
      return '$appName/$version (unknown; unknown; unknown)';
    }
  }

  /// Определяет платформу
  static String _getPlatform() {
    if (kIsWeb) {
      return 'web';
    } else if (Platform.isWindows) {
      return 'windows';
    } else if (Platform.isAndroid) {
      return 'android';
    } else if (Platform.isIOS) {
      return 'ios';
    } else if (Platform.isMacOS) {
      return 'macos';
    } else if (Platform.isLinux) {
      return 'linux';
    }
    return 'unknown';
  }

  /// Определяет тип устройства
  static Future<String> _getDeviceType() async {
    try {
      if (kIsWeb) {
        return 'web';
      } else if (Platform.isAndroid) {
        // Проверяем размер экрана для определения телефона/планшета
        // Если нет информации, считаем телефоном
        return 'phone'; // Можно улучшить с помощью screen_size
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        // iPhone - phone, iPad - tablet
        final model = iosInfo.model.toLowerCase();
        return model.contains('ipad') ? 'tablet' : 'phone';
      } else if (Platform.isWindows) {
        return 'pc';
      } else if (Platform.isMacOS) {
        return 'pc';
      } else if (Platform.isLinux) {
        return 'pc';
      }
      return 'unknown';
    } catch (e) {
      AppLogger.w('⚠️ Failed to determine device type: $e', 'UserAgent');
      return 'unknown';
    }
  }

  /// Получает имя устройства
  static Future<String> _getDeviceName() async {
    try {
      if (kIsWeb) {
        return 'Flutter-Web';
      } else if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        return androidInfo.model; // Например: "SM-G991B"
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.model; // Например: "iPhone 13"
      } else if (Platform.isWindows) {
        final windowsInfo = await _deviceInfo.windowsInfo;
        return windowsInfo.computerName;
      } else if (Platform.isMacOS) {
        final macInfo = await _deviceInfo.macOsInfo;
        return macInfo.computerName;
      } else if (Platform.isLinux) {
        final linuxInfo = await _deviceInfo.linuxInfo;
        return linuxInfo.name;
      }
      return 'unknown';
    } catch (e) {
      AppLogger.w('⚠️ Failed to get device name: $e', 'UserAgent');
      return 'unknown';
    }
  }
}
