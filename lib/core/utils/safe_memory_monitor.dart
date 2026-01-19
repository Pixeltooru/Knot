import 'dart:async';
import 'dart:io';
import 'logger.dart';

/// Безопасный монитор памяти (замена MemoryManager который вызывает зависания)
class SafeMemoryMonitor {
  static Timer? _timer;
  static bool _isMonitoring = false;
  
  static void startMonitoring() {
    if (_isMonitoring) return;
    _isMonitoring = true;
    
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        // БЕЗОПАСНО: Используем только ProcessInfo без вызова platform channels
        final rss = ProcessInfo.currentRss;
        final mb = (rss / 1048576).toInt(); // 1024 * 1024
        
        // Логируем через WebSocket, НЕ через файл
        AppLogger.d('Memory: ${mb}MB (RSS)', 'Memory');
        
        // Предупреждаем только при критических значениях
        if (mb > 200) {
          AppLogger.w('High memory usage: ${mb}MB', 'Memory');
        }
      } catch (e) {
        // Молча игнорируем ошибки чтобы не крашить приложение
      }
    });
  }
  
  static void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
    _isMonitoring = false;
  }
}
