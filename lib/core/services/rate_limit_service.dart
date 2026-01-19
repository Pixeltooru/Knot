import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../utils/logger.dart';

/// 🚫 Сервис управления блокировкой API и WebSocket
/// Блокирует ВСЕ запросы на указанное время при получении 429 или 403
class RateLimitService {
  static const String _blockKey = 'rate_limit_block';
  static const String _blockUntilKey = 'rate_limit_block_until';
  static const String _blockReasonKey = 'rate_limit_block_reason';

  late SharedPreferences _prefs;
  Timer? _checkTimer;
  
  // Callback при изменении статуса блокировки
  final List<Function(bool isBlocked, int? remainingSeconds)> _listeners = [];

  RateLimitService();

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _startBlockCheckTimer();
  }

  /// Проверяет, заблокирован ли доступ
  bool get isBlocked {
    final blockedUntil = _prefs.getInt(_blockUntilKey);
    if (blockedUntil == null) return false;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now >= blockedUntil) {
      // Блокировка истекла
      _clearBlock();
      return false;
    }
    return true;
  }

  /// Получить оставшееся время блокировки в секундах
  int? get remainingSeconds {
    final blockedUntil = _prefs.getInt(_blockUntilKey);
    if (blockedUntil == null) return null;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = (blockedUntil - now) ~/ 1000;
    return remaining > 0 ? remaining : null;
  }

  /// Получить время блокировки в миллисекундах
  int? get blockedUntilMs => _prefs.getInt(_blockUntilKey);

  /// Получить причину блокировки
  String? get blockReason => _prefs.getString(_blockReasonKey);

  /// Установить блокировку на основе ответа сервера
  Future<void> blockFromResponse(Map<String, dynamic> errorDetail) async {
    try {
      final blockedUntilMs = errorDetail['blocked_until'] as int?;
      final reason = errorDetail['reason'] as String? ?? 'unknown';
      final remainingSeconds = errorDetail['remaining_seconds'] as int?;

      if (blockedUntilMs != null) {
        await _prefs.setInt(_blockUntilKey, blockedUntilMs);
        await _prefs.setBool(_blockKey, true);
        await _prefs.setString(_blockReasonKey, reason);

        AppLogger.w('🚫 Заблокирован на ${remainingSeconds ?? 0} сек, причина: $reason', 'RateLimit');
        
        // Уведомляем слушателей
        _notifyListeners(true, remainingSeconds);
      }
    } catch (e) {
      AppLogger.e('Ошибка при установке блокировки', 'RateLimit', e);
    }
  }

  /// Установить блокировку вручную
  Future<void> blockManually({
    required int durationSeconds,
    String reason = 'manual',
  }) async {
    final blockedUntilMs = DateTime.now().millisecondsSinceEpoch + (durationSeconds * 1000);
    
    await _prefs.setInt(_blockUntilKey, blockedUntilMs);
    await _prefs.setBool(_blockKey, true);
    await _prefs.setString(_blockReasonKey, reason);

    AppLogger.w('🚫 Блокировка установлена на $durationSeconds сек', 'RateLimit');
    _notifyListeners(true, durationSeconds);
  }

  /// Очистить блокировку
  Future<void> clearBlock() async {
    await _clearBlock();
  }

  Future<void> _clearBlock() async {
    await _prefs.remove(_blockKey);
    await _prefs.remove(_blockUntilKey);
    await _prefs.remove(_blockReasonKey);
    
    AppLogger.i('✅ Блокировка снята', 'RateLimit');
    _notifyListeners(false, null);
  }

  /// Подписаться на изменения статуса блокировки
  void addListener(Function(bool isBlocked, int? remainingSeconds) callback) {
    _listeners.add(callback);
  }

  /// Отписаться от изменений
  void removeListener(Function(bool isBlocked, int? remainingSeconds) callback) {
    _listeners.remove(callback);
  }

  void _notifyListeners(bool isBlocked, int? remainingSeconds) {
    for (final listener in _listeners) {
      listener(isBlocked, remainingSeconds);
    }
  }

  /// Запустить таймер для проверки истечения блокировки
  void _startBlockCheckTimer() {
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(Duration(seconds: 1), (_) {
      if (isBlocked) {
        _notifyListeners(true, remainingSeconds);
      } else if (_prefs.getBool(_blockKey) ?? false) {
        // Блокировка только что истекла
        _notifyListeners(false, null);
      }
    });
  }

  void dispose() {
    _checkTimer?.cancel();
    _listeners.clear();
  }
}

/// Riverpod провайдер для RateLimitService
final rateLimitServiceProvider = Provider<RateLimitService>((ref) {
  final service = RateLimitService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Провайдер для проверки, заблокирован ли доступ
final isRateLimitedProvider = StateProvider<bool>((ref) {
  final service = ref.watch(rateLimitServiceProvider);
  return service.isBlocked;
});

/// Провайдер для оставшегося времени блокировки
final remainingBlockTimeProvider = StateProvider<int?>((ref) {
  final service = ref.watch(rateLimitServiceProvider);
  return service.remainingSeconds;
});
