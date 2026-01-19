import 'dart:io' as io;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../features/notifications/services/native_notification_service.dart';
import '../../features/firebase/services/firebase_service.dart';
import '../../features/logging/services/app_logger_service.dart';
import '../utils/logger.dart';
import '../services/app_version_service.dart';
import '../services/app_launcher.dart';
import '../services/auth_token_manager.dart';

/// Результат инициализации приложения
class AppInitializationResult {
  final bool success;
  final String? error;
  final List<int>? hiveEncryptionKey;
  final NativeNotificationService? nativeNotificationService;
  
  AppInitializationResult({
    required this.success,
    this.error,
    this.hiveEncryptionKey,
    this.nativeNotificationService,
  });
}

/// Централизованный инициализатор приложения
/// Отвечает за инициализацию всех сервисов в правильном порядке
class AppInitializer {
  static final AppInitializer _instance = AppInitializer._internal();
  factory AppInitializer() => _instance;
  AppInitializer._internal();
  
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;
  
  NativeNotificationService? _nativeNotificationService;
  NativeNotificationService? get nativeNotificationService => _nativeNotificationService;
  
  /// Инициализация всех сервисов приложения
  Future<AppInitializationResult> initialize() async {
    if (_isInitialized) {
      AppLogger.w('AppInitializer already initialized', 'AppInit');
      return AppInitializationResult(success: true);
    }
    
    try {
      AppLogger.lifecycle('🚀 Application starting...');
      
      // 1. Инициализация Flutter binding
      WidgetsFlutterBinding.ensureInitialized();
      AppLogger.lifecycle('✅ Flutter binding initialized');
      
      // 2. Проверка быстрого запуска
      await _checkFastStartup();
      
      // 3. Регистрация и запуск сервисов
      await _registerAndStartServices();
      
      _isInitialized = true;
      
      return AppInitializationResult(
        success: true,
        nativeNotificationService: _nativeNotificationService,
      );
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ App initialization failed', 'AppInit', e, stackTrace);
      return AppInitializationResult(
        success: false,
        error: e.toString(),
      );
    }
  }
  
  /// Проверка быстрого запуска (после background service)
  Future<void> _checkFastStartup() async {
    final prefs = await SharedPreferences.getInstance();
    final wasBackgroundServiceRunning = prefs.getBool('background_service_running') ?? false;
    
    if (wasBackgroundServiceRunning) {
      AppLogger.i('🔄 [WAKE UP] Background service was running, using fast startup', 'AppInit');
      await prefs.setBool('background_service_running', false);
      appLauncher.setFastStartup(true);
    }
  }
  
  /// Регистрация и запуск всех сервисов
  Future<void> _registerAndStartServices() async {
    // Регистрируем сервисы в лаунчере
    appLauncher.registerServices([
      // КРИТИЧЕСКИЕ СЕРВИСЫ (приоритет 0-10)
      _createLoggerService(),
      _createDuplicateInstanceCheckService(),
      _createAppVersionService(),
      _createErrorHandlerService(),
      _createLocalizationService(),
      _createAuthTokenManagerService(),
      
      // ОСНОВНЫЕ СЕРВИСЫ (приоритет 10-30)
      // Hive/Isar инициализируется в main.dart
      _createRsaAesKeysService(),
      
      // ДОПОЛНИТЕЛЬНЫЕ СЕРВИСЫ (приоритет 30+)
      _createNativeNotificationsService(),
      _createFirebaseService(),
    ]);
    
    // Запускаем лаунчер
    await appLauncher.initialize();
  }
  
  // ============ Создание дескрипторов сервисов ============
  
  ServiceDescriptor _createLoggerService() {
    return ServiceDescriptor(
      name: 'AppLogger',
      priority: 0,
      description: 'Initialize app logger service',
      initializer: () async {
        final logger = AppLoggerService();
        await logger.initialize();
        AppLogger.initialize(logger);
        AppLogger.i('✅ App logger initialized', 'AppInit');
      },
    );
  }
  
  ServiceDescriptor _createDuplicateInstanceCheckService() {
    return ServiceDescriptor(
      name: 'DuplicateInstanceCheck',
      priority: 1,
      description: 'Check for running instances (Windows only)',
      initializer: () async {
        if (!kIsWeb && io.Platform.isWindows) {
          final hasRunningInstance = await _checkForRunningInstance();
          if (hasRunningInstance) {
            throw Exception('Duplicate instance detected');
          }
        }
      },
    );
  }
  
  ServiceDescriptor _createAppVersionService() {
    return ServiceDescriptor(
      name: 'AppVersion',
      priority: 2,
      description: 'Initialize app version service',
      initializer: () async {
        await AppVersionService.initialize();
        final version = AppVersionService.getCachedVersion();
        AppLogger.i('App version: $version', 'AppInit');
      },
    );
  }
  
  ServiceDescriptor _createErrorHandlerService() {
    return ServiceDescriptor(
      name: 'ErrorHandler',
      priority: 3,
      description: 'Setup Flutter error handler',
      initializer: () async {
        FlutterError.onError = (FlutterErrorDetails details) {
          FlutterError.presentError(details);
          AppLogger.e(
            'Flutter Error: ${details.exception}',
            'FlutterError',
            details.exception,
            details.stack,
          );
        };
      },
    );
  }
  
  ServiceDescriptor _createLocalizationService() {
    return ServiceDescriptor(
      name: 'Localization',
      priority: 3,
      description: 'Initialize date formatting for Russian locale',
      initializer: () async {
        await initializeDateFormatting('ru', null);
      },
    );
  }
  
  ServiceDescriptor _createAuthTokenManagerService() {
    return ServiceDescriptor(
      name: 'AuthTokenManager',
      priority: 5,
      description: 'Initialize auth token manager (passport system)',
      initializer: () async {
        await authTokenManager.initialize();
      },
    );
  }
  
  ServiceDescriptor _createRsaAesKeysService() {
    return ServiceDescriptor(
      name: 'RSA_AES_Keys',
      priority: 12,
      description: 'Pre-generate RSA/AES encryption keys for E2EE',
      initializer: () async {
        try {
          // Ключи будут инициализированы через провайдер при необходимости
        } catch (e) {
          AppLogger.w('Failed to pre-generate RSA/AES keys: $e', 'AppInit');
        }
      },
    );
  }
  
  ServiceDescriptor _createNativeNotificationsService() {
    return ServiceDescriptor(
      name: 'NativeNotifications',
      priority: 40,
      description: 'Initialize native notifications (non-Web)',
      initializer: () async {
        if (!kIsWeb) {
          _nativeNotificationService = NativeNotificationService();
          await _nativeNotificationService!.initialize();
          await _nativeNotificationService!.requestPermissions();
        }
      },
    );
  }
  
  ServiceDescriptor _createFirebaseService() {
    return ServiceDescriptor(
      name: 'Firebase',
      priority: 42,
      description: 'Initialize Firebase (FCM, Analytics, Crashlytics)',
      initializer: () async {
        try {
          if (appLauncher.isFastStartup) {
            AppLogger.i('⏭️ [FAST STARTUP] Skipping Firebase re-initialization', 'AppInit');
            return;
          }
          
          await FirebaseService().initialize();
          AppLogger.i('🔥 Firebase initialized successfully', 'AppInit');
          
          // Логируем событие инициализации
          try {
            await FirebaseService().logEvent('app_launched', {
              'app_version': AppVersionService.getCachedVersion(),
              'timestamp': DateTime.now().toIso8601String(),
            });
            AppLogger.i('📊 [Analytics] app_launched event logged', 'AppInit');
          } catch (e) {
            AppLogger.d('Failed to log app_launched event: $e', 'AppInit');
          }
        } catch (e) {
          AppLogger.w('Failed to initialize Firebase', 'AppInit', e);
        }
      },
    );
  }
  
  // ============ Вспомогательные методы ============
  
  /// Проверка на запущенные экземпляры приложения (Windows)
  Future<bool> _checkForRunningInstance() async {
    try {
      AppLogger.i('🔍 Checking for running instances...', 'AppInit');
      
      final currentPid = io.pid;
      AppLogger.d('Current process PID: $currentPid', 'AppInit');
      
      final result = await io.Process.run(
        'tasklist',
        ['/FI', 'IMAGENAME eq mvp.exe', '/V', '/NH', '/FO', 'CSV'],
        runInShell: true,
      );
      
      if (result.exitCode == 0) {
        final output = result.stdout.toString();
        final lines = output.split('\n')
            .where((line) => line.isNotEmpty && line.contains('mvp.exe'))
            .toList();
        
        final otherInstances = lines.where((line) {
          try {
            final parts = line.split(',');
            if (parts.length > 1) {
              final pidStr = parts[1].replaceAll('"', '').trim();
              final pid = int.tryParse(pidStr);
              return pid != null && pid != currentPid;
            }
          } catch (e) {
            AppLogger.d('Failed to parse line: $line', 'AppInit');
          }
          return true;
        }).toList();
        
        if (otherInstances.isNotEmpty) {
          AppLogger.w('⚠️ Found ${otherInstances.length} other running instance(s) of mvp.exe', 'AppInit');
          return true;
        }
      }
      
      AppLogger.i('✅ No other instances found', 'AppInit');
      return false;
    } catch (e) {
      AppLogger.e('❌ Failed to check for running instances', 'AppInit', e);
      return false;
    }
  }
  
}

/// Глобальный экземпляр инициализатора
final appInitializer = AppInitializer();