import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/logger.dart';
import 'dart:convert';

/// ✅ НОВОЕ: Сервис для сохранения и восстановления состояния приложения
/// Сохраняет данные при переходе в фон и восстанавливает при пробуждении
class AppStateService {
  static final AppStateService _instance = AppStateService._internal();
  
  factory AppStateService() => _instance;
  
  AppStateService._internal();
  
  late SharedPreferences _prefs;
  bool _initialized = false;
  
  /// Инициализация сервиса
  Future<void> initialize() async {
    if (_initialized) return;
    
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
    AppLogger.i('✅ App State Service initialized', 'AppState');
  }
  
  /// Сохранить данные аутентификации
  Future<void> saveAuthData({
    required String? token,
    required String? userId,
    required String? deviceId,
    required Map<String, dynamic>? userData,
  }) async {
    try {
      if (token != null) await _prefs.setString('auth_token', token);
      if (userId != null) await _prefs.setString('user_id', userId);
      if (deviceId != null) await _prefs.setString('device_id', deviceId);
      if (userData != null) {
        await _prefs.setString('user_data', jsonEncode(userData));
      }
      
      AppLogger.i('💾 Auth data saved', 'AppState');
    } catch (e) {
      AppLogger.e('Failed to save auth data', 'AppState', e);
    }
  }
  
  /// Получить сохраненные данные аутентификации
  Future<Map<String, dynamic>?> getAuthData() async {
    try {
      final token = _prefs.getString('auth_token');
      final userId = _prefs.getString('user_id');
      final deviceId = _prefs.getString('device_id');
      final userDataJson = _prefs.getString('user_data');
      
      if (token == null || userId == null) {
        return null;
      }
      
      Map<String, dynamic>? userData;
      if (userDataJson != null) {
        userData = jsonDecode(userDataJson) as Map<String, dynamic>;
      }
      
      return {
        'token': token,
        'userId': userId,
        'deviceId': deviceId,
        'userData': userData,
      };
    } catch (e) {
      AppLogger.e('Failed to get auth data', 'AppState', e);
      return null;
    }
  }
  
  /// Установить состояние приложения (foreground/background)
  /// ✅ КРИТИЧЕСКОЕ: Это значение используется Firebase Service для определения
  /// нужно ли показывать push уведомления
  Future<void> setAppInForeground(bool isInForeground) async {
    try {
      await _prefs.setBool('app_in_foreground', isInForeground);
      AppLogger.i('📱 App state changed: ${isInForeground ? "FOREGROUND" : "BACKGROUND"}', 'AppState');
    } catch (e) {
      AppLogger.e('Failed to set app state', 'AppState', e);
    }
  }
  
  /// Получить состояние приложения
  bool getAppInForeground() {
    return _prefs.getBool('app_in_foreground') ?? true;
  }
  
  /// Установить текущий открытый чат
  Future<void> setCurrentChatId(String? chatId) async {
    try {
      if (chatId == null) {
        await _prefs.remove('current_chat_id');
      } else {
        await _prefs.setString('current_chat_id', chatId);
      }
    } catch (e) {
      AppLogger.e('Failed to set current chat', 'AppState', e);
    }
  }
  
  /// Получить текущий открытый чат
  String? getCurrentChatId() {
    return _prefs.getString('current_chat_id');
  }
  
  /// Сохранить состояние WebSocket соединения
  Future<void> saveWebSocketState({
    required bool isConnected,
    required String? lastError,
  }) async {
    try {
      await _prefs.setBool('ws_connected', isConnected);
      if (lastError != null) {
        await _prefs.setString('ws_last_error', lastError);
      }
      AppLogger.d('WebSocket state saved: connected=$isConnected', 'AppState');
    } catch (e) {
      AppLogger.e('Failed to save WebSocket state', 'AppState', e);
    }
  }
  
  /// Получить состояние WebSocket соединения
  bool wasWebSocketConnected() {
    return _prefs.getBool('ws_connected') ?? false;
  }
  
  /// Очистить все данные состояния
  Future<void> clearAppState() async {
    try {
      await _prefs.remove('app_in_foreground');
      await _prefs.remove('current_chat_id');
      await _prefs.remove('ws_connected');
      await _prefs.remove('ws_last_error');
      AppLogger.i('App state cleared', 'AppState');
    } catch (e) {
      AppLogger.e('Failed to clear app state', 'AppState', e);
    }
  }
}
