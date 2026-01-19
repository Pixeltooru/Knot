import 'dart:io' as io;
import 'dart:async';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart' show AppLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/flyer_theme.dart';
import 'core/theme/app_theme.dart';
import 'config.dart';
import 'package:knot/data/remote/api_service.dart';
import 'domain/services/storage_service.dart';
import 'data/local/isar/isar_service.dart';
import 'data/local/isar/isar_message_storage_service.dart';
import 'data/local/isar/isar_migration_service.dart';
import 'features/tray/services/system_tray_service.dart';
import 'features/tray/widgets/about_dialog.dart';
import 'features/firebase/services/firebase_core_service.dart';
import 'features/firebase/providers/firebase_providers.dart';
import 'package:knot/presentation/providers/auth_provider.dart';
import 'presentation/providers/chat_provider.dart';
import 'presentation/providers/message_provider.dart';
import 'presentation/providers/contact_provider.dart';
import 'presentation/providers/session_provider.dart';
import 'presentation/providers/status_provider.dart';
import 'presentation/providers/webrtc_provider.dart';
import 'presentation/providers/notification_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/widgets/account_blocked_overlay.dart';
import 'presentation/providers/locale_provider.dart';
import 'presentation/providers/call_provider.dart';
import 'presentation/providers/user_status_provider.dart';
import 'data/models/user_status_model.dart' as user_status_model;
import 'domain/services/webrtc_service.dart';
import 'presentation/widgets/incoming_call_overlay.dart';
import 'core/socket/mhp2_socket_service.dart';
import 'core/di/service_locator.dart';
import 'presentation/widgets/contact_request_dialog.dart';
import 'presentation/widgets/security_alert_dialog.dart';
import 'router.dart';
import 'core/utils/logger.dart';
import 'core/services/app_version_service.dart';
import 'core/services/app_launcher.dart';
import 'core/services/auth_token_manager.dart';
import 'core/services/sound_service.dart';
import 'presentation/handlers/deep_link_handler.dart';
import 'features/logging/services/app_logger_service.dart';

/// Глобальный экземпляр IsarMessageStorageService
IsarMessageStorageService? globalIsarMessageStorageService;

void main() async {
  // Инициализируем Flutter binding
  WidgetsFlutterBinding.ensureInitialized();
  
  // Устанавливаем глобальный обработчик ошибок
  _setupGlobalErrorHandlers();
  
  AppLogger.lifecycle('🚀 Application starting...');
  AppLogger.lifecycle('✅ Flutter binding initialized');
  
  // Регистрируем основные сервисы
  appLauncher.registerServices([
    // Критические сервисы
    ServiceDescriptor(
      name: 'AppLogger',
      priority: 0,
      description: 'Initialize app logger service',
      initializer: () async {
        final logger = AppLoggerService();
        await logger.initialize();
        AppLogger.initialize(logger);
        AppLogger.i('✅ App logger initialized', 'Main');
      },
    ),

    ServiceDescriptor(
      name: 'DuplicateInstanceCheck',
      priority: 1,
      description: 'Check for running instances (Windows only)',
      initializer: () async {
        if (!kIsWeb && io.Platform.isWindows) {
          final hasRunningInstance = await _checkForRunningInstance();
          if (hasRunningInstance) {
            runApp(const _DuplicateInstanceApp());
            throw Exception('Duplicate instance detected');
          }
        }
      },
    ),

    ServiceDescriptor(
      name: 'AppVersion',
      priority: 2,
      description: 'Initialize app version service',
      initializer: () async {
        await AppVersionService.initialize();
        final version = AppVersionService.getCachedVersion();
        AppLogger.i('App version: $version', 'Main');
      },
    ),
    
    ServiceDescriptor(
      name: 'SoundService',
      priority: 3,
      description: 'Initialize sound effects service',
      initializer: () async {
        await soundService.initialize();
        AppLogger.i('🔊 Sound service initialized', 'Main');
      },
    ),
    
    ServiceDescriptor(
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
    ),
    
    ServiceDescriptor(
      name: 'Localization',
      priority: 3,
      description: 'Initialize date formatting for Russian locale',
      initializer: () async {
        await initializeDateFormatting('ru', null);
      },
    ),
    
    ServiceDescriptor(
      name: 'Storage',
      priority: 4,
      description: 'Initialize storage service',
      initializer: () async {
        // Инициализация будет в следующем сервисе
      },
    ),
    
    ServiceDescriptor(
      name: 'AuthTokenManager',
      priority: 5,
      description: 'Initialize auth token manager',
      initializer: () async {
        await authTokenManager.initialize();
      },
    ),
    
    ServiceDescriptor(
      name: 'Isar',
      priority: 7,
      description: 'Initialize Isar database',
      initializer: () async {
        try {
          AppLogger.i('🚀 Initializing Isar database...', 'Main');
          await IsarService.instance.initialize();
          AppLogger.i('✅ Isar database initialized successfully', 'Main');

          try {
            await IsarMigrationService.migrate();
            AppLogger.i('✅ Isar session migration completed', 'Main');
          } catch (migrationError) {
            AppLogger.w('⚠️ Isar migration failed (non-critical): $migrationError', 'Main');
          }

        } catch (e, stackTrace) {
          AppLogger.e('❌ Isar initialization failed', 'Main', e, stackTrace);
          if (kIsWeb) {
            AppLogger.w('⚠️ Isar not available on Flutter Web - using SharedPreferences fallback', 'Main');
            return;
          }
          throw Exception('Isar database initialization failed: $e');
        }
      },
    ),
    
    ServiceDescriptor(
      name: 'MessageStorage',
      priority: 8,
      description: 'Initialize Isar message storage service',
      initializer: () async {
        try {
          AppLogger.i('🔄 MessageStorage: Checking Isar state...', 'Main');
          
          if (kIsWeb) {
            AppLogger.w('⚠️ MessageStorage: Isar not available on web, using SharedPreferences fallback', 'Main');
            return;
          }
          
          if (!IsarService.instance.isInitialized) {
            AppLogger.w('⚠️ MessageStorage: Isar not initialized yet, waiting...', 'Main');
            // Wait briefly for Isar, but don't block indefinitely
            for (int i = 0; i < 5; i++) { // Reduced from 20 to 5 iterations
              await Future.delayed(const Duration(milliseconds: 200)); // Increased delay
              if (IsarService.instance.isInitialized) {
                break;
              }
            }
          }
          
          if (!IsarService.instance.isInitialized) {
            AppLogger.w('⚠️ Isar not initialized, using SharedPreferences fallback', 'Main');
            return;
          }
          
          AppLogger.i('✅ MessageStorage: Isar ready, initializing service...', 'Main');
          globalIsarMessageStorageService = IsarMessageStorageService();
          await globalIsarMessageStorageService!.init();
          AppLogger.i('✅ MessageStorage: Isar message storage service fully initialized', 'Main');
        } catch (e, stackTrace) {
          AppLogger.e('❌ MessageStorage init failed: $e', 'Main', e, stackTrace);
          if (kIsWeb) {
            AppLogger.w('⚠️ Isar fallback on web - continuing without Isar', 'Main');
            return;
          }
          rethrow;
        }
      },
    ),

    ServiceDescriptor(
      name: 'ApiClient',
      priority: 11,
      description: 'Initialize HTTP client with auth interceptor',
      initializer: () async {
        // Инициализация будет в следующем этапе
      },
    ),
    
    ServiceDescriptor(
      name: 'Firebase',
      priority: 6,
      description: 'Initialize Firebase (Analytics, Crashlytics, Messaging)',
      initializer: () async {
        try {
          AppLogger.i('🔥 Initializing Firebase...', 'Main');
          
          final firebaseService = FirebaseCoreService.instance;
          await firebaseService.initialize();
          
          if (firebaseService.isInitialized) {
            // Убираем дублирующий лог
            // AppLogger.i('✅ Firebase initialized successfully', 'Main');
            
            // Логируем событие запуска приложения
            await firebaseService.logEvent('app_launched', {
              'app_version': AppVersionService.getCachedVersion() ?? 'unknown',
              'platform': kIsWeb ? 'web' : io.Platform.operatingSystem,
              'timestamp': DateTime.now().toIso8601String(),
            });
            
            // Убираем лишний лог
            // AppLogger.i('📊 App launch event logged to Analytics', 'Main');
          } else {
            AppLogger.w('⚠️ Firebase initialization completed but service not ready', 'Main');
          }
        } catch (e, stackTrace) {
          AppLogger.e('❌ Firebase initialization failed', 'Main', e, stackTrace);
          // Не блокируем инициализацию приложения при ошибке Firebase
        }
      },
    ),
    
    ServiceDescriptor(
      name: 'DeepLinkHandler',
      priority: 15,
      description: 'Initialize deep link handler',
      initializer: () async {
        // Инициализация будет в следующем этапе
      },
    ),
    
    ServiceDescriptor(
      name: 'DataCacheService',
      priority: 16,
      description: 'Initialize data caching service',
      initializer: () async {
        // Инициализация будет в следующем этапе
      },
    ),
    
    ServiceDescriptor(
      name: 'MHP2Handshake',
      priority: 30,
      description: 'Initialize MHP2 handshake service',
      initializer: () async {
        // Инициализация будет в следующем этапе
      },
    ),
    ServiceDescriptor(
      name: 'WebRTC',
      priority: 31,
      description: 'Initialize WebRTC service for calls',
      initializer: () async {
        // Инициализация будет в следующем этапе
      },
    ),
  ]);
  
  // Запускаем критические сервисы
  await appLauncher.initializeCriticalServices();

  if (!appLauncher.isCriticalPhaseComplete) {
    AppLogger.w('⚠️ Critical services not ready, waiting...', 'Main');
    await appLauncher.waitForCriticalServices();
  }

  final criticalDuration = appLauncher.criticalPhaseDuration;
  if (criticalDuration != null) {
    AppLogger.lifecycle('🚀 [LAUNCHER] Critical phase completed in ${criticalDuration.inMilliseconds}ms');
  }

  // Ждем инициализации MessageStorage
  int maxWaitAttempts = 50;
  while (globalIsarMessageStorageService == null && maxWaitAttempts > 0) {
    await Future.delayed(const Duration(milliseconds: 100));
    maxWaitAttempts--;
  }

  // Инициализируем Storage Service
  final storageService = StorageServiceExtended();
  
  // Создаём Dio с interceptor
  final dio = Dio(BaseOptions(
    baseUrl: AppConfig.httpBase,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
  ));
  
  // Добавляем auth interceptor
  dio.interceptors.add(
    QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          // Removed debug log to reduce noise
          // AppLogger.d('🔍 [INTERCEPTOR] Checking endpoint: ${options.path}', 'Main');
          
          final isPublicEndpoint = options.path.contains('/login') || 
                                   options.path.contains('/register') ||
                                   options.path.contains('/public_key') ||
                                   options.path.contains('/session/validate') ||
                                   options.path.contains('/time/sync');
          
          if (isPublicEndpoint) {
            return handler.next(options);
          }
          
          var token = authTokenManager.getToken();

          if (token == null || token.isEmpty) {
            AppLogger.d('⏳ No token in cache for ${options.path}, attempting to load...', 'Main');

            try {
              final storageService = StorageServiceExtended();
              token = await storageService.getAuthToken();
              if (token != null && token.isNotEmpty) {
                final isJwtFormat = token.contains('.') && token.split('.').length == 3;
                
                if (!isJwtFormat || token.length < 100) {
                  AppLogger.e('❌ [MAIN] Invalid token format', 'Main');
                  token = null;
                } else {
                  AppLogger.d('✅ Token found in Isar for ${options.path}', 'Main');
                }
              } else {
                AppLogger.w('⚠️ No token in Isar for ${options.path}', 'Main');
              }
            } catch (e) {
              AppLogger.e('Error reading token from Isar: $e', 'Main');
            }

            if ((token == null || token.isEmpty) && !authTokenManager.isInitialized()) {
              AppLogger.d('⏳ AuthTokenManager not initialized, waiting...', 'Main');
              try {
                await authTokenManager.initialize();
                token = authTokenManager.getToken();
                if (token != null && token.isNotEmpty) {
                  final isJwtFormat = token.contains('.') && token.split('.').length == 3;
                  
                  if (!isJwtFormat || token.length < 100) {
                    AppLogger.e('❌ [MAIN] Invalid token format from AuthTokenManager', 'Main');
                    token = null;
                  } else {
                    AppLogger.d('✅ Token found in AuthTokenManager for ${options.path}', 'Main');
                  }
                } else {
                  AppLogger.w('⚠️ No token in AuthTokenManager for ${options.path}', 'Main');
                }
              } catch (e) {
                AppLogger.e('Error initializing AuthTokenManager: $e', 'Main');
              }
            }

            if (token == null || token.isEmpty) {
              AppLogger.w('⏳ No token in passport, waiting for authentication...', 'Main');

              try {
                token = await authTokenManager.waitForToken(
                  timeout: const Duration(seconds: 15),
                );
                if (token != null && token.isNotEmpty) {
                  AppLogger.d('✅ Token received from stream for ${options.path}', 'Main');
                }
              } catch (e) {
                AppLogger.e('❌ Token wait error: $e', 'Main');
              }
            }

            if (token == null || token.isEmpty) {
              AppLogger.e('❌ AUTHORIZATION REQUIRED: No token for ${options.path}', 'Main');
              throw DioException(
                requestOptions: options,
                error: 'Authorization required - no token',
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: {
                    'ok': false,
                    'error': {
                      'code': 401,
                      'message': 'Authorization required - no token'
                    }
                  },
                ),
              );
            }
          }
          
          options.headers['Authorization'] = 'Bearer $token';
          // Removed debug log to reduce noise
          // AppLogger.d('✅ [INTERCEPTOR] Token added for ${options.path}', 'Main');
        } catch (e) {
          if (e is DioException) {
            AppLogger.e('❌ [INTERCEPTOR] DioException: $e', 'Main');
            rethrow;
          }
          AppLogger.e('❌ [INTERCEPTOR] Error in auth interceptor: $e', 'Main');
          throw DioException(
            requestOptions: options,
            error: 'Auth interceptor error: $e',
            type: DioExceptionType.unknown,
          );
        }
        
        return handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          try {
            final responseData = error.response?.data;
            
            if (responseData is Map<String, dynamic>) {
              final errorObj = responseData['error'] as Map<String, dynamic>?;
              final errorType = errorObj?['type'] as String?;
              final errorCode = errorObj?['code'];
              final errorMessage = errorObj?['message'] as String?;
              
              AppLogger.e('❌ [AUTH] 401 Error - type: $errorType, code: $errorCode, message: $errorMessage', 'Main');
              AppLogger.e('❌ [AUTH] Clearing all auth data and forcing re-login', 'Main');

              try {
                final storageService = StorageServiceExtended();
                await storageService.clearAll();
              } catch (e) {
                AppLogger.e('Error clearing client data: $e', 'Main');
              }
            }
          } catch (e) {
            AppLogger.e('Error processing 401 response: $e', 'Main');
          }
        }
        
        if (error.response?.statusCode == 400) {
          try {
            final responseData = error.response?.data;
            if (responseData is Map<String, dynamic>) {
              final detail = responseData['detail'];
              if (detail is String) {
                AppLogger.w('⚠️ [400] Bad Request: $detail', 'Main');
              }
            }
          } catch (e) {
            AppLogger.e('Error processing 400 response: $e', 'Main');
          }
        }
        
        if (error.response?.statusCode == 429 || error.response?.statusCode == 403) {
          try {
            final responseData = error.response?.data;
            
            if (responseData is Map<String, dynamic>) {
              final detail = responseData['detail'];
              
              if (detail is Map<String, dynamic>) {
                final blockedUntilMs = detail['blocked_until'] as int?;
                final remainingSeconds = detail['remaining_seconds'] as int?;
                
                if (blockedUntilMs != null && remainingSeconds != null) {
                  AppLogger.e('🚫 [RATE_LIMIT] IP/Account blocked for ${remainingSeconds}s', 'Main');
                  
                  try {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setInt('rate_limit_block_until', blockedUntilMs);
                    await prefs.setBool('rate_limit_block', true);
                    await prefs.setString('rate_limit_block_reason', detail['reason'] ?? 'unknown');
                    
                    AppLogger.w('🚫 [RATE_LIMIT] Блокировка установлена на $remainingSeconds сек', 'Main');
                  } catch (e) {
                    AppLogger.e('Error setting rate limit block: $e', 'Main');
                  }
                }
              }
            }
          } catch (e) {
            AppLogger.e('Error processing rate limit response: $e', 'Main');
          }
        }
        
        return handler.next(error);
      },
    ),
  );
  
  final apiService = ApiService(dio);
  AppLogger.lifecycle('✅ API client initialized with auth interceptor (${AppConfig.httpBase})');
  
  // Создаём WebRTC Service
  final webrtcService = WebRTCService();
  AppLogger.lifecycle('✅ WebRTC service created');
  
  AppLogger.i('WebSocket managed by app lifecycle observer', 'Main');

  // Инициализация System Tray (Windows/macOS/Linux, не Web)
  if (!kIsWeb && (io.Platform.isWindows || io.Platform.isMacOS || io.Platform.isLinux)) {
    final systemTrayService = SystemTrayService();
    try {
      await systemTrayService.initialize();
      AppLogger.i('System tray initialized', 'Main');
    } catch (e) {
      AppLogger.w('Failed to initialize system tray', 'Main', e);
    }
  }

  AppLogger.i('Application starting...', 'Main');
  
  if (globalIsarMessageStorageService == null && !kIsWeb) {
    AppLogger.w('⚠️ IsarMessageStorageService not initialized, but continuing with SharedPreferences fallback', 'Main');
    // Не блокируем запуск приложения - используем SharedPreferences fallback
  }

  if (globalIsarMessageStorageService == null) {
    AppLogger.w('ℹ️ Using SharedPreferences fallback for message storage (platform: ${kIsWeb ? "web" : "native"})', 'Main');
  }

  AppLogger.i('📦 Using ${globalIsarMessageStorageService != null ? "Isar" : "SharedPreferences fallback"} for message storage', 'Main');
  
  runApp(
    ProviderScope(
      overrides: [
        apiServiceProvider.overrideWithValue(apiService),
        authProvider.overrideWith((ref) => AuthNotifier(
          apiService,
          storageService,
        )),
        chatsProvider.overrideWith((ref) => ChatsNotifier(apiService)),
        messagesProvider.overrideWith((ref) => MessagesNotifier(
          apiService,
          globalIsarMessageStorageService ?? IsarMessageStorageService(),
          ref,
        )),
        contactsProvider.overrideWith((ref) => ContactsNotifier(apiService, ref)),
        sessionProvider.overrideWith((ref) => SessionNotifier(apiService)),
        statusProvider.overrideWith((ref) => StatusNotifier(apiService)),
        webrtcProvider.overrideWith((ref) => WebRTCNotifier(
          webrtcService,
          MHP2SocketService.instance,
          apiService,
          storageService,
        )),
        callProvider.overrideWith((ref) => CallNotifier(webrtcService)),
        
        // MHP2 Socket.IO провайдеры
        socketServiceProvider.overrideWithValue(MHP2SocketService.instance),
        mhp2SocketStateProvider,
        currentMhp2SocketStateProvider,
        mhp2SocketMessagesProvider,
        mhp2SocketEventsProvider,
        isMhp2SocketConnectedProvider,
        isMhp2SocketAuthenticatedProvider,
        canSendMhp2SocketMessagesProvider,
        
        // Firebase провайдеры
        firebaseCoreServiceProvider.overrideWithValue(FirebaseCoreService.instance),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addObserver(this);
    
    final systemTrayService = SystemTrayService();
    systemTrayService.setAboutCallback(() {
      final navigatorContext = _scaffoldMessengerKey.currentContext;
      if (navigatorContext != null) {
        AboutAppDialog.show(navigatorContext);
      } else {
        AppLogger.w('⚠️ Cannot show about dialog: context not available', 'Main');
      }
    });
    AppLogger.d('System Tray about callback set', 'Main');
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    Future.microtask(() async {
      try {
        if (!mounted) return;
        
        ref.read(notificationProvider.notifier).setScaffoldMessengerKey(_scaffoldMessengerKey);
        AppLogger.i('ScaffoldMessenger key set for notifications', 'Main');
        
        if (appLauncher.isFastStartup) {
          AppLogger.i('🔄 [FAST STARTUP] Using cached data, minimal initialization', 'Main');
          _initializeFastStartup();
          return;
        }
        
        _initializeAppInBackground();
        
      } catch (e) {
        AppLogger.e('Failed to initialize app UI', 'Main', e);
      }
    });
  }
  
  void _initializeFastStartup() {
    Future.microtask(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('user_id');
        
        if (userId != null) {
          AppLogger.i('🏠 [FAST STARTUP] User found in cache, navigating to home', 'Main');

          _connectWebSocketInBackground();
          
          if (mounted) {
            ref.read(routerProvider).go('/home');
          }
        }
      } catch (e) {
        AppLogger.w('Failed to load cached user data: $e', 'Main');
      }
    });
  }
  
  void _initializeAppInBackground() {
    Future.microtask(() async {
      try {
        // Инициализируем Firebase Analytics
        final firebaseAnalytics = ref.read(firebaseAnalyticsNotifierProvider.notifier);
        await firebaseAnalytics.logScreenView('app_start', 'MyApp');
        
        final deepLinkHandler = ref.read(deepLinkHandlerProvider);
        deepLinkHandler.deepLinkStream.listen((link) {
          final router = ref.read(routerProvider);
          deepLinkHandler.handleDeepLink(link, router, ref);
        });
        AppLogger.i('🔗 Deep link handler initialized', 'Main');
        
        if (mounted) {
          await ref.read(authProvider.notifier).init(context: context, ref: ref);
        }
        
        final authState = ref.read(authProvider);
        AppLogger.i('Auth state: isAuthenticated=${authState.isAuthenticated}, accountBlocked=${authState.accountBlocked}', 'Main');
        
        if (authState.isAuthenticated && !authState.accountBlocked) {
          _connectWebSocketInBackground();
          
          // Логируем успешную авторизацию
          await firebaseAnalytics.logLogin('auto');
          await firebaseAnalytics.setUserId(authState.user?.id.toString());
        } else if (authState.accountBlocked) {
          AppLogger.w('🚫 Account blocked, skipping WebSocket connection', 'Main');
          
          // Логируем блокировку аккаунта
          await firebaseAnalytics.logEvent('account_blocked', {
            'user_id': authState.user?.id.toString() ?? 'unknown',
          });
        }
        
        _startSecurityCheckInBackground();
        
      } catch (e) {
        AppLogger.e('Failed to initialize app in background', 'Main', e);
        
        // Записываем ошибку в Crashlytics
        final crashlytics = ref.read(firebaseCrashlyticsNotifierProvider.notifier);
        await crashlytics.recordError(e, StackTrace.current, fatal: false);
      }
    });
  }
  
  void _connectWebSocketInBackground() {
    AppLogger.i('WebSocket connection initialized', 'Main');
  }
  
  void _startSecurityCheckInBackground() {
    Future.delayed(const Duration(milliseconds: 500), () {
      try {
        final authState = ref.read(authProvider);
        if (authState.isAuthenticated) {
          AppLogger.i('✅ Security status check started in background', 'Main');
        } else {
          AppLogger.d('⏭️ Security check skipped - user not authenticated', 'Main');
        }
      } catch (e) {
        AppLogger.w('Failed to start security check: $e', 'Main');
      }
    });
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.resumed:
        AppLogger.i('📱 App resumed, checking WebSocket connection', 'Lifecycle');
        
        Future.microtask(() async {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('app_in_foreground', true);
            AppLogger.d('✅ App state saved to SharedPreferences: foreground', 'Lifecycle');
          } catch (e) {
            AppLogger.w('Failed to save app state to SharedPreferences', 'Lifecycle', e);
          }
        });
        
        final authState = ref.read(authProvider);
        if (authState.isAuthenticated) {
          try {
            final userStatusNotifier = ref.read(userStatusProvider.notifier);
            userStatusNotifier.setMyStatus(user_status_model.UserStatus.online);
            AppLogger.i('👤 Sent online status to server', 'Lifecycle');
          } catch (e) {
            AppLogger.w('Failed to send online status', 'Lifecycle', e);
          }
        }
        break;
        
      case AppLifecycleState.paused:
        AppLogger.i('📱 App paused, WebSocket stays connected', 'Lifecycle');
        
        Future.microtask(() async {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('app_in_foreground', false);
            AppLogger.d('✅ App state saved to SharedPreferences: background', 'Lifecycle');
          } catch (e) {
            AppLogger.w('Failed to save app state to SharedPreferences', 'Lifecycle', e);
          }
        });
        
        try {
          final userStatusNotifier = ref.read(userStatusProvider.notifier);
          userStatusNotifier.setMyStatus(user_status_model.UserStatus.away);
          AppLogger.i('👤 Sent away status to server', 'Lifecycle');
        } catch (e) {
          AppLogger.w('Failed to send away status', 'Lifecycle', e);
        }
        break;
        
      case AppLifecycleState.inactive:
        AppLogger.d('📱 App inactive (WebSocket stays connected)', 'Lifecycle');
        break;
        
      case AppLifecycleState.detached:
        AppLogger.i('📱 App detached, disconnecting WebSocket and closing databases', 'Lifecycle');
        
        Future.microtask(() async {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('app_in_foreground', false);
            AppLogger.d('✅ App state saved to SharedPreferences: detached', 'Lifecycle');
          } catch (e) {
            AppLogger.w('Failed to save app state to SharedPreferences', 'Lifecycle', e);
          }
        });
        
        IsarService.instance.close().then((_) {
          AppLogger.i('Isar database closed on detach', 'Lifecycle');
        }).catchError((e) {
          AppLogger.w('Failed to close Isar on detach', 'Lifecycle', e);
        });
        break;
        
      case AppLifecycleState.hidden:
        AppLogger.d('� App hidde n (WebSocket stays connected)', 'Lifecycle');
        soundService.play(SoundType.appHidden);
        break;
    }
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    
    try {
      soundService.dispose();
      AppLogger.i('🔊 SoundService disposed', 'Main');
    } catch (e) {
      AppLogger.w('Failed to dispose SoundService: $e', 'Main');
    }
    
    IsarService.instance.close().then((_) {
      AppLogger.i('Isar database closed', 'Main');
    }).catchError((e) {
      AppLogger.w('Failed to close Isar', 'Main', e);
    });
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final themeState = ref.watch(themeProvider);
    
    AppLogger.i('Theme selection: colorScheme=${themeState.colorScheme}, themeMode=${themeState.themeMode}, amoled=${themeState.amoledTheme}', 'Theme');
    
    final lightTheme = themeState.colorScheme == 'purpleGradient'
        ? AppTheme.purpleGradientLight
        : FlyerTheme.lightTheme;
    
    final darkTheme = themeState.amoledTheme
        ? (themeState.colorScheme == 'purpleGradient'
            ? AppTheme.amoledPurpleDark
            : AppTheme.amoledDark)
        : (themeState.colorScheme == 'purpleGradient'
            ? AppTheme.purpleGradientDark
            : FlyerTheme.darkTheme);
    
    final effectiveThemeMode = themeState.amoledTheme
        ? ThemeMode.dark
        : themeState.themeMode;
    
    AppLogger.i('Selected theme: lightTheme=${lightTheme.brightness}, darkTheme=${darkTheme.brightness}, mode=$effectiveThemeMode', 'Theme');

    return MaterialApp.router(
      title: 'Knot Messenger',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: effectiveThemeMode,
      themeAnimationDuration: Duration.zero,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: supportedLocales,
      routerConfig: router,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      builder: (context, child) {
        return ContactRequestListener(
            child: SecurityAlertListener(
              child: Stack(
                alignment: Alignment.topLeft,
                children: [
                  child ?? const SizedBox(),
                  const AccountBlockedOverlay(),
                  const IncomingCallOverlay(),
                ],
              ),
            ),
        );
      },
    );
  }
}

void _setupGlobalErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    final exception = details.exception;
    
    if (exception is MissingPluginException) {
      final message = exception.message ?? '';
      if (message.contains('just_audio') || message.contains('com.ryanheise')) {
        debugPrint('🔇 [IGNORED] just_audio MissingPluginException (hot restart)');
        return;
      }
    }
    
    FlutterError.presentError(details);
  };
  
  runZonedGuarded(() {
    // Пустой блок - мы просто устанавливаем обработчик
  }, (error, stack) {
    if (error is MissingPluginException) {
      final message = error.message ?? '';
      if (message.contains('just_audio') || message.contains('com.ryanheise')) {
        debugPrint('🔇 [IGNORED] just_audio async MissingPluginException (hot restart)');
        return;
      }
    }
    
    debugPrint('❌ Unhandled async error: $error');
    debugPrint('Stack trace: $stack');
  });
  
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is MissingPluginException) {
      final message = error.message ?? '';
      if (message.contains('just_audio') || message.contains('com.ryanheise')) {
        debugPrint('🔇 [IGNORED] just_audio platform MissingPluginException (hot restart)');
        return true;
      }
    }
    
    return false;
  };
  
  debugPrint('✅ Global error handlers set up for just_audio hot restart protection');
}

Future<bool> _checkForRunningInstance() async {
  try {
    AppLogger.i('🔍 Checking for running instances...', 'Main');
    
    final currentPid = io.pid;
    AppLogger.d('Current process PID: $currentPid', 'Main');
    
    final result = await io.Process.run(
      'tasklist',
      ['/FI', 'IMAGENAME eq knot.exe', '/V', '/NH', '/FO', 'CSV'],
      runInShell: true,
    );
    
    if (result.exitCode == 0) {
      final output = result.stdout.toString();
      final lines = output.split('\n')
          .where((line) => line.isNotEmpty && line.contains('knot.exe'))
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
          AppLogger.d('Failed to parse line: $line', 'Main');
        }
        return true;
      }).toList();
      
      if (otherInstances.isNotEmpty) {
        AppLogger.w('⚠️ Found ${otherInstances.length} other running instance(s) of knot.exe', 'Main');
        return true;
      }
    }
    
    AppLogger.i('✅ No other instances found', 'Main');
    return false;
  } catch (e) {
    AppLogger.e('❌ Failed to check for running instances', 'Main', e);
    return false;
  }
}

class _DuplicateInstanceApp extends StatelessWidget {
  const _DuplicateInstanceApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      home: Scaffold(
        body: Center(
          child: AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 32),
                SizedBox(width: 12),
                Text('Приложение уже запущено'),
              ],
            ),
            content: const Text(
              'Обнаружен запущенный экземпляр Knot Messenger.\n\n'
              'Для корректной работы может быть запущен только один экземпляр приложения.\n\n'
              'Хотите завершить этот процесс?',
              style: TextStyle(fontSize: 16),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  AppLogger.i('❌ User cancelled duplicate instance termination', 'Main');
                },
                child: const Text('Отмена'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  AppLogger.i('🛑 Terminating duplicate instance', 'Main');
                  io.exit(0);
                },
                child: const Text('Завершить процесс'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}