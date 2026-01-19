import 'dart:async';
import '../utils/logger.dart';

/// ✅ Сервис для повторной отправки сообщений с exponential backoff
/// 
/// Решает проблему: сообщения могут теряться или не правильно обрабатываться,
/// и сейчас нет failback механизма ни на сервере ни на клиенте.
/// 
/// Реализует:
/// - Exponential backoff (2s, 4s, 8s)
/// - Максимум 3 попытки
/// - Отмена retry для конкретного сообщения
/// - Очередь pending сообщений
class MessageRetryService {
  static const String _tag = 'MessageRetry';
  static const int maxRetries = 3;
  static const Duration baseDelay = Duration(seconds: 2);
  
  final Map<String, int> _retryCount = {};
  final Map<String, Timer> _pendingTimers = {};
  final Map<String, Completer<bool>> _pendingCompleters = {};
  
  /// Callback для отправки сообщения
  final Future<bool> Function(String messageId, Map<String, dynamic> message)? onSendMessage;
  
  /// Callback при достижении максимума попыток
  final void Function(String messageId, String error)? onMaxRetriesReached;
  
  MessageRetryService({
    this.onSendMessage,
    this.onMaxRetriesReached,
  });
  
  /// Добавить сообщение в очередь retry
  Future<bool> retryWithBackoff(
    String messageId,
    Map<String, dynamic> message,
    Future<bool> Function() sendFn,
  ) async {
    final attempts = _retryCount[messageId] ?? 0;
    
    if (attempts >= maxRetries) {
      AppLogger.e('❌ Max retries ($maxRetries) reached for $messageId', _tag);
      _cleanup(messageId);
      onMaxRetriesReached?.call(messageId, 'Max retries reached');
      return false;
    }
    
    // Exponential backoff: 2s, 4s, 8s
    final delay = baseDelay * (1 << attempts);
    AppLogger.d(
      '⏳ Retry $messageId in ${delay.inSeconds}s (attempt ${attempts + 1}/$maxRetries)',
      _tag,
    );
    
    final completer = Completer<bool>();
    _pendingCompleters[messageId] = completer;
    
    _pendingTimers[messageId] = Timer(delay, () async {
      if (_pendingCompleters[messageId]?.isCompleted ?? true) {
        return;
      }
      
      try {
        final success = await sendFn();
        
        if (success) {
          AppLogger.i('✅ Retry successful for $messageId', _tag);
          _cleanup(messageId);
          if (!completer.isCompleted) {
            completer.complete(true);
          }
        } else {
          // Увеличиваем счетчик и пробуем снова
          _retryCount[messageId] = attempts + 1;
          _pendingTimers.remove(messageId);
          _pendingCompleters.remove(messageId);
          
          final result = await retryWithBackoff(messageId, message, sendFn);
          if (!completer.isCompleted) {
            completer.complete(result);
          }
        }
      } catch (e) {
        AppLogger.e('❌ Retry failed for $messageId: $e', _tag);
        
        // Увеличиваем счетчик и пробуем снова
        _retryCount[messageId] = attempts + 1;
        _pendingTimers.remove(messageId);
        _pendingCompleters.remove(messageId);
        
        final result = await retryWithBackoff(messageId, message, sendFn);
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      }
    });
    
    return completer.future;
  }
  
  /// Отменить retry для конкретного сообщения
  void cancelRetry(String messageId) {
    AppLogger.d('🚫 Cancelling retry for $messageId', _tag);
    _cleanup(messageId);
  }
  
  /// Отменить все pending retry
  void cancelAll() {
    AppLogger.d('🚫 Cancelling all retries (${_pendingTimers.length} pending)', _tag);
    
    for (final messageId in _pendingTimers.keys.toList()) {
      _cleanup(messageId);
    }
  }
  
  /// Проверить есть ли pending retry для сообщения
  bool hasPendingRetry(String messageId) {
    return _pendingTimers.containsKey(messageId);
  }
  
  /// Получить количество попыток для сообщения
  int getRetryCount(String messageId) {
    return _retryCount[messageId] ?? 0;
  }
  
  /// Получить количество pending retry
  int get pendingCount => _pendingTimers.length;
  
  /// Очистка ресурсов для конкретного сообщения
  void _cleanup(String messageId) {
    _retryCount.remove(messageId);
    _pendingTimers[messageId]?.cancel();
    _pendingTimers.remove(messageId);
    
    final completer = _pendingCompleters.remove(messageId);
    if (completer != null && !completer.isCompleted) {
      completer.complete(false);
    }
  }
  
  /// Освобождение всех ресурсов
  void dispose() {
    cancelAll();
    _retryCount.clear();
  }
}

/// ✅ Очередь сообщений для отправки
class MessageQueue {
  static const String _tag = 'MessageQueue';
  static const int maxQueueSize = 100;
  
  final List<QueuedMessage> _queue = [];
  final MessageRetryService _retryService;
  
  MessageQueue(this._retryService);
  
  /// Добавить сообщение в очередь
  void enqueue(QueuedMessage message) {
    if (_queue.length >= maxQueueSize) {
      AppLogger.w('⚠️ Queue full, removing oldest message', _tag);
      _queue.removeAt(0);
    }
    
    _queue.add(message);
    AppLogger.d('📥 Message queued: ${message.messageId} (queue size: ${_queue.length})', _tag);
  }
  
  /// Получить и удалить первое сообщение из очереди
  QueuedMessage? dequeue() {
    if (_queue.isEmpty) return null;
    return _queue.removeAt(0);
  }
  
  /// Обработать всю очередь
  Future<void> processQueue(Future<bool> Function(QueuedMessage) sendFn) async {
    AppLogger.i('🔄 Processing message queue (${_queue.length} messages)', _tag);
    
    while (_queue.isNotEmpty) {
      final message = _queue.first;
      
      final success = await _retryService.retryWithBackoff(
        message.messageId,
        message.data,
        () => sendFn(message),
      );
      
      if (success) {
        _queue.removeAt(0);
      } else {
        // Если не удалось отправить после всех попыток, удаляем из очереди
        _queue.removeAt(0);
        AppLogger.e('❌ Failed to send message ${message.messageId} after retries', _tag);
      }
    }
    
    AppLogger.i('✅ Queue processing complete', _tag);
  }
  
  /// Получить размер очереди
  int get length => _queue.length;
  
  /// Проверить пуста ли очередь
  bool get isEmpty => _queue.isEmpty;
  
  /// Очистить очередь
  void clear() {
    _queue.clear();
    AppLogger.d('🗑️ Queue cleared', _tag);
  }
}

/// Сообщение в очереди
class QueuedMessage {
  final String messageId;
  final Map<String, dynamic> data;
  final DateTime queuedAt;
  final int priority;
  
  QueuedMessage({
    required this.messageId,
    required this.data,
    DateTime? queuedAt,
    this.priority = 0,
  }) : queuedAt = queuedAt ?? DateTime.now();
  
  Map<String, dynamic> toJson() => {
    'message_id': messageId,
    'data': data,
    'queued_at': queuedAt.toIso8601String(),
    'priority': priority,
  };
  
  factory QueuedMessage.fromJson(Map<String, dynamic> json) {
    return QueuedMessage(
      messageId: json['message_id'] as String,
      data: json['data'] as Map<String, dynamic>,
      queuedAt: DateTime.parse(json['queued_at'] as String),
      priority: json['priority'] as int? ?? 0,
    );
  }
}