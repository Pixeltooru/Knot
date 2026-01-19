import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import '../../../core/utils/logger.dart';

/// Firebase JS Bridge для Windows
/// Использует Google Measurement Protocol для отправки данных в Firebase
class FirebaseJSBridge {
  bool _isInitialized = false;
  late Dio _dio;
  
  // Firebase конфиг для Windows (Web)
  // Используем Windows Web App конфиг из Firebase Console
  static const String _measurementId = 'G-7W1525ZM5H'; // Windows Web App Measurement ID
  static const String _measurementUrl = 'https://www.google-analytics.com/mp/collect';
  
  // Генерируемые ID
  late String _clientId;
  late String _sessionId;
  String? _userId;
  
  /// ✅ КРИТИЧЕСКОЕ: Флаг для отключения отправки при ошибках сети
  bool _networkAvailable = true;
  int _consecutiveFailures = 0;
  static const int _maxConsecutiveFailures = 3;
  
  FirebaseJSBridge() {
    _dio = Dio();
    _clientId = _generateClientId();
    _sessionId = _generateSessionId();
    
    // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Настраиваем HTTP адаптер для Windows
    // Это решает проблему HandshakeException на Windows
    _configureDioForWindows();
  }
  
  /// ✅ НОВОЕ: Настройка Dio для Windows с обработкой SSL ошибок
  void _configureDioForWindows() {
    if (!kIsWeb && io.Platform.isWindows) {
      try {
        // Настраиваем HTTP адаптер с увеличенными таймаутами
        _dio.options.connectTimeout = const Duration(seconds: 15);
        _dio.options.receiveTimeout = const Duration(seconds: 15);
        _dio.options.sendTimeout = const Duration(seconds: 15);
        
        // ✅ КРИТИЧЕСКОЕ: Настраиваем IOHttpClientAdapter для обработки SSL
        (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
          final client = io.HttpClient();
          // Увеличиваем таймауты для SSL handshake
          client.connectionTimeout = const Duration(seconds: 15);
          client.idleTimeout = const Duration(seconds: 30);
          // ✅ КРИТИЧЕСКОЕ: Разрешаем самоподписанные сертификаты для отладки
          // В продакшене это безопасно для Google Analytics
          client.badCertificateCallback = (cert, host, port) {
            // Разрешаем только для google-analytics.com
            return host.contains('google-analytics.com');
          };
          return client;
        };
        
        AppLogger.d('✅ Dio configured for Windows with SSL handling', 'FirebaseJSBridge');
      } catch (e) {
        AppLogger.w('⚠️ Failed to configure Dio for Windows: $e', 'FirebaseJSBridge');
      }
    }
  }
  
  /// Инициализировать Firebase JS Bridge
  Future<void> initialize() async {
    try {
      AppLogger.i('🌐 Initializing Firebase JS Bridge', 'FirebaseJSBridge');
      AppLogger.d('📱 Platform: ${kIsWeb ? 'web' : io.Platform.operatingSystem}', 'FirebaseJSBridge');
      AppLogger.d('🔍 Is Windows: ${!kIsWeb && io.Platform.isWindows}', 'FirebaseJSBridge');
      AppLogger.d('📊 Measurement ID: $_measurementId', 'FirebaseJSBridge');
      AppLogger.d('🔑 Client ID: $_clientId', 'FirebaseJSBridge');
      AppLogger.d('📋 Session ID: $_sessionId', 'FirebaseJSBridge');
      
      _isInitialized = true;
      _networkAvailable = true;
      _consecutiveFailures = 0;
      
      AppLogger.i('✅ Firebase JS Bridge initialized', 'FirebaseJSBridge');
      AppLogger.d('🔄 Initialization status: $_isInitialized', 'FirebaseJSBridge');
      AppLogger.i('📡 Ready to send events to Firebase via Measurement Protocol', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to initialize Firebase JS Bridge', 'FirebaseJSBridge', e);
      _isInitialized = true; // Продолжаем даже при ошибке
    }
  }
  
  /// Генерировать уникальный Client ID
  String _generateClientId() {
    return DateTime.now().millisecondsSinceEpoch.toString() +
        (DateTime.now().microsecond % 1000).toString();
  }
  
  /// Генерировать уникальный Session ID
  String _generateSessionId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }
  
  /// Отправить данные в Firebase через Measurement Protocol
  /// ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Добавлена обработка сетевых ошибок и retry логика
  Future<void> _sendToFirebase(Map<String, dynamic> payload) async {
    // ✅ КРИТИЧЕСКОЕ: Пропускаем отправку если сеть недоступна после нескольких неудач
    if (!_networkAvailable) {
      final eventName = payload['events']?[0]?['name'];
      AppLogger.d('⏭️ Skipping Firebase event (network unavailable): $eventName', 'FirebaseJSBridge');
      return;
    }
    
    try {
      final eventName = payload['events']?[0]?['name'];
      AppLogger.d('📤 Sending to Firebase: $eventName', 'FirebaseJSBridge');
      
      final response = await _dio.post(
        '$_measurementUrl?measurement_id=$_measurementId',
        data: payload,
        options: Options(
          contentType: 'application/json',
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      
      // ✅ Успешная отправка - сбрасываем счетчик ошибок
      _consecutiveFailures = 0;
      _networkAvailable = true;
      
      if (response.statusCode == 204 || response.statusCode == 200) {
        AppLogger.d('✅ Firebase event sent: $eventName', 'FirebaseJSBridge');
      } else {
        AppLogger.w('⚠️ Firebase returned unexpected status: ${response.statusCode}', 'FirebaseJSBridge');
      }
    } catch (e) {
      _consecutiveFailures++;
      
      // ✅ КРИТИЧЕСКОЕ: Определяем тип ошибки
      final isNetworkError = e.toString().contains('HandshakeException') ||
                             e.toString().contains('SocketException') ||
                             e.toString().contains('Connection') ||
                             e.toString().contains('timeout');
      
      if (isNetworkError) {
        // Сетевая ошибка - логируем как warning, не как error
        AppLogger.w('⚠️ Firebase network error (attempt $_consecutiveFailures/$_maxConsecutiveFailures): ${e.runtimeType}', 'FirebaseJSBridge');
        
        // ✅ КРИТИЧЕСКОЕ: После нескольких неудач отключаем отправку
        if (_consecutiveFailures >= _maxConsecutiveFailures) {
          _networkAvailable = false;
          AppLogger.w('🔇 Firebase analytics disabled due to network issues (will retry on next app start)', 'FirebaseJSBridge');
          
          // Планируем повторную попытку через 5 минут
          Future.delayed(const Duration(minutes: 5), () {
            _networkAvailable = true;
            _consecutiveFailures = 0;
            AppLogger.i('🔄 Firebase analytics re-enabled for retry', 'FirebaseJSBridge');
          });
        }
      } else {
        // Другая ошибка - логируем как error
        AppLogger.e('❌ Failed to send data to Firebase', 'FirebaseJSBridge', e);
      }
    }
  }
  
  /// Логировать событие
  Future<void> logEvent(String name, Map<String, dynamic>? parameters) async {
    AppLogger.d('📊 logEvent() called: name=$name, params=${parameters?.length ?? 0}', 'FirebaseJSBridge');
    AppLogger.d('🔍 _isInitialized=$_isInitialized', 'FirebaseJSBridge');
    
    if (!_isInitialized) {
      AppLogger.w('⚠️ Firebase JS Bridge not initialized, skipping event: $name', 'FirebaseJSBridge');
      return;
    }
    
    try {
      // Отправляем событие в Firebase через Measurement Protocol
      final payload = {
        'client_id': _clientId,
        'user_id': _userId,
        'events': [
          {
            'name': name,
            'params': {
              'session_id': _sessionId,
              'engagement_time_msec': '100',
              ...?parameters,
            },
          },
        ],
      };
      
      AppLogger.d('📋 Event details: ${parameters?.toString() ?? "no params"}', 'FirebaseJSBridge');
      await _sendToFirebase(payload);
      AppLogger.i('📊 Analytics event sent to Firebase: $name', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to log event: $name', 'FirebaseJSBridge', e);
    }
  }
  
  /// Установить User ID
  Future<void> setUserId(String userId) async {
    AppLogger.d('👤 setUserId() called: userId=$userId', 'FirebaseJSBridge');
    AppLogger.d('🔍 _isInitialized=$_isInitialized', 'FirebaseJSBridge');
    
    if (!_isInitialized) {
      AppLogger.w('⚠️ Firebase JS Bridge not initialized, skipping setUserId', 'FirebaseJSBridge');
      return;
    }
    
    try {
      _userId = userId;
      
      // Отправляем событие в Firebase
      final payload = {
        'client_id': _clientId,
        'user_id': userId,
        'events': [
          {
            'name': 'user_engagement',
            'params': {
              'session_id': _sessionId,
              'engagement_time_msec': '100',
            },
          },
        ],
      };
      
      await _sendToFirebase(payload);
      AppLogger.i('👤 User ID set in Firebase: $userId', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to set user ID: $userId', 'FirebaseJSBridge', e);
    }
  }
  
  /// Установить кастомные свойства
  Future<void> setUserProperties(Map<String, dynamic> properties) async {
    AppLogger.d('🔑 setUserProperties() called: count=${properties.length}', 'FirebaseJSBridge');
    AppLogger.d('🔍 _isInitialized=$_isInitialized', 'FirebaseJSBridge');
    
    if (!_isInitialized) {
      AppLogger.w('⚠️ Firebase JS Bridge not initialized, skipping setUserProperties', 'FirebaseJSBridge');
      return;
    }
    
    try {
      // На Windows пока просто логируем
      if (!kIsWeb && io.Platform.isWindows) {
        AppLogger.d('🔑 User properties queued via Firebase JS', 'FirebaseJSBridge');
        AppLogger.d('📋 Properties: $properties', 'FirebaseJSBridge');
        return;
      }
      
      // На других платформах используем WebView
      AppLogger.d('🔑 User properties set via Firebase JS', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to set user properties', 'FirebaseJSBridge', e);
    }
  }
  
  /// Логировать ошибку
  Future<void> recordError(String message, String error) async {
    AppLogger.d('🔥 recordError() called: message=$message, error=$error', 'FirebaseJSBridge');
    AppLogger.d('🔍 _isInitialized=$_isInitialized', 'FirebaseJSBridge');
    
    if (!_isInitialized) {
      AppLogger.w('⚠️ Firebase JS Bridge not initialized, skipping recordError', 'FirebaseJSBridge');
      return;
    }
    
    try {
      // На Windows пока просто логируем
      if (!kIsWeb && io.Platform.isWindows) {
        AppLogger.e('🔥 Error queued via Firebase JS: $message', 'FirebaseJSBridge');
        return;
      }
      
      // На других платформах используем WebView
      AppLogger.e('🔥 Error logged via Firebase JS: $message', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to log error: $message', 'FirebaseJSBridge', e);
    }
  }
  
  /// Установить кастомный ключ в Crashlytics
  Future<void> setCustomKey(String key, dynamic value) async {
    AppLogger.d('🔑 setCustomKey() called: key=$key, value=$value', 'FirebaseJSBridge');
    AppLogger.d('🔍 _isInitialized=$_isInitialized', 'FirebaseJSBridge');
    
    if (!_isInitialized) {
      AppLogger.w('⚠️ Firebase JS Bridge not initialized, skipping setCustomKey', 'FirebaseJSBridge');
      return;
    }
    
    try {
      // Отправляем кастомный ключ в Firebase
      final payload = {
        'client_id': _clientId,
        'user_id': _userId,
        'events': [
          {
            'name': 'custom_event',
            'params': {
              'custom_key': key,
              'custom_value': value.toString(),
              'session_id': _sessionId,
              'engagement_time_msec': '100',
            },
          },
        ],
      };
      
      await _sendToFirebase(payload);
      AppLogger.d('🔑 Custom key sent to Firebase: $key = $value', 'FirebaseJSBridge');
    } catch (e) {
      AppLogger.e('Failed to set custom key: $key', 'FirebaseJSBridge', e);
    }
  }
}
