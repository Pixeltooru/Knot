import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../../../core/utils/logger.dart';
import 'message_entity.dart';
import 'session_entity.dart';

/// Сервис для работы с Isar базой данных
/// Заменяет Hive для более надежного хранения без проблем с file lock
class IsarService {
  static IsarService? _instance;
  static Isar? _isar;
  
  /// Singleton instance
  static IsarService get instance {
    _instance ??= IsarService._();
    return _instance!;
  }
  
  IsarService._();
  
  /// Получить экземпляр Isar
  Isar? get isar => _isar;
  
  /// Проверка инициализации
  bool get isInitialized => _isar != null && _isar!.isOpen;
  
  /// Инициализация Isar
  Future<void> initialize({String? encryptionKey}) async {
    if (_isar != null && _isar!.isOpen) {
      AppLogger.d('✅ Isar already initialized', 'IsarService');
      return;
    }

    try {
      AppLogger.i('🚀 Initializing Isar database...', 'IsarService');

      // ✅ КРИТИЧЕСКОЕ: На Flutter Web Isar недоступен - используем SharedPreferences
      if (kIsWeb) {
        AppLogger.w('⚠️ Isar not available on Flutter Web, using SharedPreferences fallback', 'IsarService');
        AppLogger.i('ℹ️ Web platform detected: Isar database skipped (not supported)', 'IsarService');
        return;
      }

      String? directory;

      // ✅ ИСПРАВЛЕНИЕ: Используем AppData\Local вместо Documents для избежания проблем с OneDrive
      Directory appDir;
      if (Platform.isWindows) {
        // На Windows используем AppData\Local для избежания синхронизации OneDrive
        final appData = Platform.environment['LOCALAPPDATA'];
        if (appData != null) {
          appDir = Directory(path.join(appData, 'Knot'));
        } else {
          // Fallback на getApplicationSupportDirectory
          appDir = await getApplicationSupportDirectory();
        }
      } else {
        // На других платформах используем стандартную директорию
        appDir = await getApplicationSupportDirectory();
      }

      directory = path.join(appDir.path, 'isar_data');

      // Создаем директорию если не существует
      final dir = Directory(directory);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
        AppLogger.d('📁 Created Isar directory: $directory', 'IsarService');
      }

      AppLogger.d('📂 Isar path: $directory', 'IsarService');

      _isar = await Isar.open(
        [
          MessageEntitySchema,
          SessionEntitySchema,
          EncryptionKeyEntitySchema,
          DeviceEntitySchema,
          UserDataEntitySchema,
          AuthTokenEntitySchema,
          ContactEntitySchema,
          AvatarEntitySchema,
          SettingsEntitySchema,
          CacheEntitySchema,
          SyncEntitySchema,
          NotificationSettingsEntitySchema,
          PrivacySettingsEntitySchema,
          SessionDataEntitySchema,
        ],
        directory: directory,
        name: 'knot_database',
        inspector: false, // Отключаем inspector в production
      ).timeout(
        const Duration(seconds: 10), // Reduced timeout from 30s to 10s
        onTimeout: () => throw TimeoutException('Isar initialization timeout after 10s'),
      );

      AppLogger.i('✅ Isar database initialized successfully', 'IsarService');

    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to initialize Isar', 'IsarService', e, stackTrace);

      // ✅ Обработка timeout
      if (e is TimeoutException) {
        AppLogger.w('⏱️ Isar initialization timeout, clearing database and retrying...', 'IsarService');
        try {
          String? directory;
          Directory appDir;
          if (Platform.isWindows) {
            final appData = Platform.environment['LOCALAPPDATA'];
            if (appData != null) {
              appDir = Directory(path.join(appData, 'Knot'));
            } else {
              appDir = await getApplicationSupportDirectory();
            }
          } else {
            appDir = await getApplicationSupportDirectory();
          }
          directory = path.join(appDir.path, 'isar_data');

          final dir = Directory(directory);
          if (await dir.exists()) {
            await dir.delete(recursive: true);
            AppLogger.i('🗑️ Cleared Isar database directory due to timeout', 'IsarService');
            await dir.create(recursive: true);
          }
          
          // Повторяем с более коротким timeout
          _isar = await Isar.open(
            [
              MessageEntitySchema,
              SessionEntitySchema,
              EncryptionKeyEntitySchema,
              DeviceEntitySchema,
              UserDataEntitySchema,
              AuthTokenEntitySchema,
              ContactEntitySchema,
              AvatarEntitySchema,
              SettingsEntitySchema,
              CacheEntitySchema,
              SyncEntitySchema,
              NotificationSettingsEntitySchema,
              PrivacySettingsEntitySchema,
              SessionDataEntitySchema,
            ],
            directory: directory,
            name: 'knot_database',
            inspector: false,
          ).timeout(
            const Duration(seconds: 15), // Reduced from 60s to 15s
            onTimeout: () => throw TimeoutException('Isar reinitialization timeout after 15s'),
          );
          
          AppLogger.i('✅ Isar initialized successfully after timeout recovery', 'IsarService');
          return;
        } catch (retryError, retryStack) {
          AppLogger.e('❌ Failed to recover from Isar timeout', 'IsarService', retryError, retryStack);
          // Don't rethrow - let the app continue with SharedPreferences fallback
          AppLogger.w('⚠️ Continuing without Isar - using SharedPreferences fallback', 'IsarService');
          return;
        }
      }

      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Обработка ошибки "Collection id is invalid"
      // Эта ошибка возникает когда схема базы данных несовместима
      if (e.toString().contains('Collection id is invalid') ||
          e.toString().contains('IllegalArg') ||
          e.toString().contains('isar_core.dart')) {

        AppLogger.w('⚠️ Isar schema incompatible, clearing database and retrying...', 'IsarService');

        try {
          String? directory;
          Directory appDir;
          if (Platform.isWindows) {
            final appData = Platform.environment['LOCALAPPDATA'];
            if (appData != null) {
              appDir = Directory(path.join(appData, 'Knot'));
            } else {
              appDir = await getApplicationSupportDirectory();
            }
          } else {
            appDir = await getApplicationSupportDirectory();
          }
          directory = path.join(appDir.path, 'isar_data');

          // Очищаем директорию с базой данных
          final dir = Directory(directory);
          if (await dir.exists()) {
            try {
              await dir.delete(recursive: true);
              AppLogger.i('🗑️ Cleared corrupted Isar database directory', 'IsarService');
            } catch (deleteError) {
              // Если не можем удалить (файл заблокирован), пропускаем инициализацию Isar
              if (deleteError.toString().contains('занят другим процессом') || 
                  deleteError.toString().contains('Access is denied') ||
                  deleteError.toString().contains('errno = 32')) {
                AppLogger.w('⚠️ Isar database locked by another process, skipping Isar initialization', 'IsarService');
                // Не устанавливаем _isInitialized = false, оставляем как есть
                return; // Выходим без ошибки, приложение будет использовать SharedPreferences
              }
              rethrow;
            }

            // Создаем директорию заново
            await dir.create(recursive: true);
            AppLogger.d('📁 Recreated Isar directory: $directory', 'IsarService');
          }

          // Повторяем инициализацию
          AppLogger.i('🔄 Retrying Isar initialization...', 'IsarService');

          _isar = await Isar.open(
            [
              MessageEntitySchema,
              SessionEntitySchema,
              EncryptionKeyEntitySchema,
              DeviceEntitySchema,
              UserDataEntitySchema,
              AuthTokenEntitySchema,
              ContactEntitySchema,
              AvatarEntitySchema,
              SettingsEntitySchema,
              CacheEntitySchema,
              SyncEntitySchema,
              NotificationSettingsEntitySchema,
              PrivacySettingsEntitySchema,
              SessionDataEntitySchema,
            ],
            directory: directory,
            name: 'knot_database',
            inspector: false, // Отключаем inspector в production
          ).timeout(
            const Duration(seconds: 10), // Reduced from 30s to 10s
            onTimeout: () => throw TimeoutException('Isar reinitialization timeout after 10s'),
          );

          AppLogger.i('✅ Isar database reinitialized successfully after clearing', 'IsarService');
          return;

        } catch (retryError, retryStack) {
          AppLogger.e('❌ Failed to reinitialize Isar after clearing', 'IsarService', retryError, retryStack);
          // Don't rethrow - let the app continue with SharedPreferences fallback
          AppLogger.w('⚠️ Continuing without Isar - using SharedPreferences fallback', 'IsarService');
          return;
        }
      }

      // For other errors - don't rethrow, let app continue with SharedPreferences
      AppLogger.w('⚠️ Isar initialization failed, continuing with SharedPreferences fallback', 'IsarService');
      return;
    }
  }
  
  /// Закрыть базу данных
  Future<void> close() async {
    if (_isar != null && _isar!.isOpen) {
      await _isar!.close();
      _isar = null;
    }
  }
  
  /// Очистить все данные
  Future<void> clearAll() async {
    if (_isar == null || !_isar!.isOpen) {
      AppLogger.w('⚠️ Isar not initialized, cannot clear', 'IsarService');
      return;
    }
    
    await _isar!.writeTxn(() async {
      await _isar!.clear();
    });
    
    AppLogger.i('🗑️ All Isar data cleared', 'IsarService');
  }
  
  /// Получить размер базы данных
  Future<int> getDatabaseSize() async {
    if (_isar == null || !_isar!.isOpen) {
      return 0;
    }

    try {
      if (!kIsWeb) {
        // ✅ ИСПРАВЛЕНИЕ: Используем тот же путь что и при инициализации
        Directory appDir;
        if (Platform.isWindows) {
          final appData = Platform.environment['LOCALAPPDATA'];
          if (appData != null) {
            appDir = Directory(path.join(appData, 'Knot'));
          } else {
            appDir = await getApplicationSupportDirectory();
          }
        } else {
          appDir = await getApplicationSupportDirectory();
        }

        final dbPath = path.join(appDir.path, 'isar_data', 'knot_database.isar');
        final file = File(dbPath);
        if (await file.exists()) {
          return await file.length();
        }
      }
    } catch (e) {
      AppLogger.w('Failed to get database size: $e', 'IsarService');
    }

    return 0;
  }
}