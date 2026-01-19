
import 'package:uuid/uuid.dart';
import '../utils/logger.dart';
import '../../domain/services/storage_service.dart';

/// Сервис для управления персистентным device_id в Isar
///
/// Решает проблему: при каждом входе создается новая сессия,
/// потому что device_id генерировался динамически.
///
/// Теперь device_id сохраняется в Isar и остается
/// постоянным между перезапусками приложения.
class DeviceIdService {
  static const String _tag = 'DeviceId';
  static const String _storageKey = 'persistent_device_id';
  static const int _deviceIdLength = 16;

  static final StorageServiceExtended _storage = StorageServiceExtended();
  static String? _cachedDeviceId;
  
  /// Получить device_id (из кэша или SecureStorage)
  /// Если не существует - генерирует новый и сохраняет
  static Future<String> getDeviceId() async {
    // Возвращаем из кэша если есть
    if (_cachedDeviceId != null) {
      AppLogger.d('📱 Using cached device_id: $_cachedDeviceId', _tag);
      return _cachedDeviceId!;
    }
    
    try {
      // Пытаемся загрузить из Isar
      final storedId = await _storage.getData(_storageKey);
      
      if (storedId != null && storedId.length == _deviceIdLength) {
        _cachedDeviceId = storedId;
        AppLogger.i('📂 Loaded device_id from storage: $storedId', _tag);
        return storedId;
      }
      
      // Генерируем новый если не найден или невалидный
      final newDeviceId = _generateDeviceId();
      await _storage.saveData(_storageKey, newDeviceId);
      _cachedDeviceId = newDeviceId;
      
      AppLogger.i('🆕 Generated new device_id: $newDeviceId', _tag);
      return newDeviceId;
    } catch (e) {
      AppLogger.e('❌ Failed to get device_id from storage', _tag, e);
      
      // Fallback: генерируем временный ID (не сохраняем)
      final fallbackId = _generateDeviceId();
      AppLogger.w('⚠️ Using fallback device_id: $fallbackId', _tag);
      return fallbackId;
    }
  }
  
  /// Генерация нового device_id (16 символов hex)
  static String _generateDeviceId() {
    final uuid = const Uuid().v4().replaceAll('-', '');
    return uuid.substring(0, _deviceIdLength);
  }
  
  /// Сброс device_id (при logout или для тестирования)
  static Future<void> resetDeviceId() async {
    try {
      await _storage.deleteData(_storageKey);
      _cachedDeviceId = null;
      AppLogger.i('🗑️ Device ID reset', _tag);
    } catch (e) {
      AppLogger.e('❌ Failed to reset device_id', _tag, e);
    }
  }
  
  /// Проверка наличия сохраненного device_id
  static Future<bool> hasStoredDeviceId() async {
    try {
      final storedId = await _storage.getData(_storageKey);
      return storedId != null && storedId.length == _deviceIdLength;
    } catch (e) {
      return false;
    }
  }
  
  /// Очистка кэша (для тестирования)
  static void clearCache() {
    _cachedDeviceId = null;
  }
}