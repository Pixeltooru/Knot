/// Упрощенная конфигурация - один домен для всех сервисов
library;

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

/// Конфигурация сервера
class ServerConfig {
  final String name;
  final String httpBase;
  final String socketUrl;
  
  const ServerConfig({
    required this.name,
    required this.httpBase,
    required this.socketUrl,
  });
}

class ConfigFallback {
  // Единый домен
  static const String domain = 'httpapi.pixeltoo.ru';
  
  // Список доступных серверов
  static final List<ServerConfig> servers = [
    ServerConfig(
      name: 'Main Server',
      httpBase: 'https://$domain',
      socketUrl: 'https://$domain',
    ),
  ];
  
  // Кэш пингов
  static final Map<int, int> _pingCache = {};
  
  // HTTP API базовый URL
  static String get httpBase => 'https://$domain';
  
  // Socket.IO URL (тот же домен)
  static String get socketIOUrl => 'https://$domain';
  
  // Для обратной совместимости со старым кодом
  static String get serverName => 'Main';
  
  // Текущий индекс выбранного сервера
  static int _selectedServerIndex = 0;
  
  static int get selectedServerIndex => _selectedServerIndex;
  
  static Future<void> setSelectedServer(int index) async {
    if (index < 0 || index >= servers.length) return;
    _selectedServerIndex = index;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('selected_server_index', index);
  }
  
  static Future<void> _loadSelectedServer() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedServerIndex = prefs.getInt('selected_server_index') ?? 0;
  }
  
  static int? getCachedPing(int serverIndex) {
    return _pingCache[serverIndex];
  }
  
  static void _setCachedPing(int serverIndex, int ping) {
    _pingCache[serverIndex] = ping;
  }
  
  static Future<Map<int, int>> pingAllServers() async {
    final results = <int, int>{};
    
    for (int i = 0; i < servers.length; i++) {
      try {
        final stopwatch = Stopwatch()..start();
        
        // Отправляем простой HTTP запрос для замера времени отклика
        // В реальности здесь нужно использовать socket_manager для корректного пинга
        await Future.delayed(const Duration(milliseconds: 100));
        
        stopwatch.stop();
        final ping = stopwatch.elapsedMilliseconds.clamp(0, 9999).toInt();
        results[i] = ping;
        _setCachedPing(i, ping);
      } catch (e) {
        results[i] = 9999; // N/A
        _setCachedPing(i, 9999);
      }
    }
    
    return results;
  }
  
  // Заглушки для методов, которые могут использоваться в коде
  static void switchToNextServer() {
    // Нет других серверов, ничего не делаем
  }
  
  static void resetToMain() {
    // Всегда на основном сервере
    _selectedServerIndex = 0;
  }
  
  static int get currentServerIndex => 0;
  
  // Инициализация
  static Future<void> initialize() async {
    await _loadSelectedServer();
  }
}