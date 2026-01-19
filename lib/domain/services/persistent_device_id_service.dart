import 'dart:math';
import 'storage_service.dart';
import '../../core/utils/logger.dart';

/// Сервис для управления persistent device_id в Isar
///
/// Гарантирует что device_id:
/// 1. Генерируется один раз при первом запуске
/// 2. Сохраняется в Isar для надежности
/// 3. Переиспользуется при каждом запуске приложения
/// 4. Не меняется при переустановке приложения (если storage не очищен)
class PersistentDeviceIdService {
  static const String _tag = 'PersistentDeviceIdService';

  // Ключи для хранения
  static const String _deviceIdVersionKey = 'persistent_device_id_version';
  static const int _currentVersion = 3;  // Увеличена версия для миграции на Isar

  final StorageServiceExtended storage;

  /// In-memory кэш для device_id
  /// Предотвращает повторные чтения из storage в рамках одной сессии
  static String? _cachedDeviceId;

  PersistentDeviceIdService(this.storage);

  /// Получает или генерирует persistent device_id
  ///
  /// Алгоритм:
  /// 1. Проверяем in-memory кэш (самый быстрый)
  /// 2. Проверяем Isar через StorageService
  /// 3. Если нигде нет → генерируем новый и сохраняем в Isar
  Future<String> getOrGenerateDeviceId() async {
    try {
      // Шаг 0: Проверяем in-memory кэш
      if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
        AppLogger.d(
          '⚡ Using cached device_id: ${_cachedDeviceId!.substring(0, 4)}...',
          _tag,
        );
        return _cachedDeviceId!;
      }

      // Шаг 1: Пробуем получить из Isar через StorageService
      String? savedDeviceId;
      try {
        savedDeviceId = await storage.getDeviceId();
        if (savedDeviceId != null && savedDeviceId.isNotEmpty) {
          AppLogger.i('✅ Device ID loaded from Isar: ${savedDeviceId.substring(0, 4)}...', _tag);
        }
      } catch (e) {
        AppLogger.w('Failed to read device_id from Isar: $e', _tag);
      }

      final savedVersion = await _getStoredVersion();

      AppLogger.d(
        '🔍 Checking storage: savedDeviceId=${savedDeviceId != null ? "${savedDeviceId.substring(0, 4)}..." : "null"}, version=$savedVersion',
        _tag,
      );

      if (savedDeviceId != null && savedDeviceId.isNotEmpty) {
        // Device ID найден
        _cachedDeviceId = savedDeviceId;  // Кэшируем

        // Обновляем версию если нужно
        if (savedVersion != _currentVersion) {
          AppLogger.w(
            '⚠️ Device ID version mismatch: stored=$savedVersion, current=$_currentVersion. Migrating...',
            _tag,
          );
          await _saveVersion(_currentVersion);
          await storage.saveDeviceId(savedDeviceId); // Пересохраняем
        }

        AppLogger.i(
          '✅ Using existing persistent device_id: ${savedDeviceId.substring(0, 4)}... (version: $_currentVersion)',
          _tag,
        );
        return savedDeviceId;
      }

      // Device ID не существует → генерируем новый
      final newDeviceId = _generateDeviceId();
      AppLogger.w(
        '🆕 No existing device_id found, generating new: ${newDeviceId.substring(0, 4)}...',
        _tag,
      );

      // Сохраняем новый device_id в Isar
      try {
        await storage.saveDeviceId(newDeviceId);
        await _saveVersion(_currentVersion);
        _cachedDeviceId = newDeviceId;  // Кэшируем
        AppLogger.i(
          '✅ Generated and saved new persistent device_id: ${newDeviceId.substring(0, 4)}... (version: $_currentVersion)',
          _tag,
        );
      } catch (e) {
        AppLogger.e(
          '❌ Failed to save persistent device_id',
          _tag,
          e,
        );
        // Кэшируем даже если сохранение не удалось - для текущей сессии
        _cachedDeviceId = newDeviceId;
      }

      return newDeviceId;
    } catch (e) {
      AppLogger.e(
        '❌ Error in getOrGenerateDeviceId',
        _tag,
        e,
      );
      // Fallback: генерируем временный device_id если все сломалось
      final fallbackId = _generateDeviceId();
      AppLogger.w(
        '⚠️ Using fallback device_id: ${fallbackId.substring(0, 4)}...',
        _tag,
      );
      _cachedDeviceId = fallbackId;  // Кэшируем для текущей сессии
      return fallbackId;
    }
  }

  /// Генерирует новый device_id
  /// 
  /// Формат: 16 символов hex (64 бита)
  /// Пример: "a1b2c3d4e5f6g7h8"
  String _generateDeviceId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final deviceId = hex.substring(0, 16);
    
    AppLogger.d(
      '🔧 Generated new device_id: $deviceId',
      _tag,
    );
    
    return deviceId;
  }

  /// Сохраняет версию device_id формата
  Future<void> _saveVersion(int version) async {
    try {
      await storage.saveData(_deviceIdVersionKey, version.toString());
    } catch (e) {
      AppLogger.w(
        'Failed to save device_id version',
        _tag,
        e,
      );
    }
  }

  /// Получает сохраненную версию device_id формата
  Future<int> _getStoredVersion() async {
    try {
      final versionStr = await storage.getData(_deviceIdVersionKey);
      if (versionStr != null) {
        return int.tryParse(versionStr) ?? 0;
      }
    } catch (e) {
      AppLogger.w(
        'Failed to get device_id version',
        _tag,
        e,
      );
    }
    return 0;
  }

  /// Проверяет существует ли persistent device_id
  Future<bool> hasPersistedDeviceId() async {
    try {
      // ✅ Сначала проверяем кэш
      if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
        return true;
      }
      final deviceId = await storage.getDeviceId();
      return deviceId != null && deviceId.isNotEmpty;
    } catch (e) {
      AppLogger.e(
        'Error checking if persistent device_id exists',
        _tag,
        e,
      );
      return false;
    }
  }

  /// Удаляет persistent device_id (для тестирования или сброса)
  /// ⚠️ ВНИМАНИЕ: Это создаст новую сессию на сервере при следующем входе!
  Future<void> clearPersistedDeviceId() async {
    try {
      // ⚠️ ВНИМАНИЕ: Это удалит persistent device_id!
      // Используйте только для тестирования или явного сброса

      // Очищаем кэш
      _cachedDeviceId = null;

      // Удаляем из Isar через StorageService
      await storage.deleteData('device_id');
      await storage.deleteData(_deviceIdVersionKey);

      AppLogger.w(
        '⚠️ Cleared persistent device_id from storage',
        _tag,
      );
    } catch (e) {
      AppLogger.e(
        'Failed to clear persistent device_id',
        _tag,
        e,
      );
    }
  }

  /// Получает информацию о persistent device_id для отладки
  Future<Map<String, dynamic>> getDeviceIdInfo() async {
    try {
      final deviceId = await storage.getDeviceId();
      final version = await _getStoredVersion();
      final exists = deviceId != null && deviceId.isNotEmpty;

      return {
        'exists': exists,
        'device_id': deviceId != null ? '${deviceId.substring(0, 4)}...' : null,
        'device_id_full': deviceId,  // Для отладки
        'version': version,
        'current_version': _currentVersion,
        'is_current': version == _currentVersion,
        'cached': _cachedDeviceId != null,
        'cached_id': _cachedDeviceId != null ? '${_cachedDeviceId!.substring(0, 4)}...' : null,
      };
    } catch (e) {
      AppLogger.e(
        'Error getting device_id info',
        _tag,
        e,
      );
      return {
        'exists': false,
        'error': e.toString(),
        'cached': _cachedDeviceId != null,
      };
    }
  }
  
  /// ✅ НОВОЕ: Очищает только in-memory кэш (не удаляет из storage)
  /// Используется при logout для принудительного перечитывания из storage
  void clearCache() {
    _cachedDeviceId = null;
    AppLogger.d('🧹 Device ID cache cleared', _tag);
  }
  
  /// ✅ НОВОЕ: Принудительно устанавливает device_id (для миграции)
  Future<void> forceSetDeviceId(String deviceId) async {
    try {
      await storage.saveDeviceId(deviceId);
      await _saveVersion(_currentVersion);
      _cachedDeviceId = deviceId;
      AppLogger.i(
        '✅ Force set device_id: ${deviceId.substring(0, 4)}...',
        _tag,
      );
    } catch (e) {
      AppLogger.e('Failed to force set device_id', _tag, e);
      rethrow;
    }
  }
}
