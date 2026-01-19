import 'dart:async';
import 'dart:isolate';
import '../utils/logger.dart';

/// Обработчик ошибок с изоляцией потоков
/// Каждый критический сервис работает в своем изоляте с детекцией крашей
class IsolateErrorHandler {
  static IsolateErrorHandler? _instance;
  static IsolateErrorHandler get instance => _instance ??= IsolateErrorHandler._();
  IsolateErrorHandler._();

  final Map<String, _IsolateInfo> _isolates = {};
  final StreamController<IsolateError> _errorController = StreamController.broadcast();
  
  Stream<IsolateError> get errorStream => _errorController.stream;

  /// Запустить изолят с обработкой ошибок
  Future<SendPort?> spawnIsolate({
    required String name,
    required void Function(dynamic) entryPoint,
    dynamic message,
    Duration? timeout,
  }) async {
    try {
      AppLogger.i('Spawning isolate: $name', 'IsolateHandler');
      
      final receivePort = ReceivePort();
      final errorPort = ReceivePort();
      final exitPort = ReceivePort();
      
      // Создаем изолят
      final isolate = await Isolate.spawn(
        entryPoint,
        message ?? receivePort.sendPort,
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
        debugName: name,
      );
      
      // Сохраняем информацию об изоляте
      _isolates[name] = _IsolateInfo(
        isolate: isolate,
        receivePort: receivePort,
        errorPort: errorPort,
        exitPort: exitPort,
        startTime: DateTime.now(),
      );
      
      // Слушаем ошибки
      errorPort.listen((errorData) {
        _handleIsolateError(name, errorData);
      });
      
      // Слушаем выход
      exitPort.listen((exitData) {
        _handleIsolateExit(name, exitData);
      });
      
      // Таймаут для детекции зависания
      if (timeout != null) {
        Timer(timeout, () {
          if (_isolates.containsKey(name)) {
            _handleIsolateTimeout(name, timeout);
          }
        });
      }
      
      AppLogger.i('Isolate spawned successfully: $name', 'IsolateHandler');
      
      // Возвращаем SendPort для коммуникации
      final completer = Completer<SendPort>();
      receivePort.listen((message) {
        if (message is SendPort && !completer.isCompleted) {
          completer.complete(message);
        }
      });
      
      try {
        return await completer.future.timeout(
          const Duration(seconds: 5),
        );
      } on TimeoutException {
        AppLogger.w('Isolate $name did not send SendPort', 'IsolateHandler');
        return null;
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to spawn isolate: $name', 'IsolateHandler', e, stackTrace);
      _errorController.add(IsolateError(
        isolateName: name,
        error: e,
        stackTrace: stackTrace,
        type: IsolateErrorType.spawnFailed,
      ));
      return null;
    }
  }

  /// Обработка ошибки в изоляте
  void _handleIsolateError(String name, dynamic errorData) {
    AppLogger.e('Isolate error in $name', 'IsolateHandler', errorData);
    
    final error = errorData is List && errorData.isNotEmpty ? errorData[0] : errorData;
    final stackTrace = errorData is List && errorData.length > 1 ? errorData[1] : null;
    
    _errorController.add(IsolateError(
      isolateName: name,
      error: error,
      stackTrace: stackTrace,
      type: IsolateErrorType.runtime,
    ));
    
    // Перезапускаем изолят если он критический
    _restartIsolate(name);
  }

  /// Обработка выхода изолята
  void _handleIsolateExit(String name, dynamic exitData) {
    AppLogger.w('Isolate exited: $name', 'IsolateHandler', exitData);
    
    final info = _isolates[name];
    if (info != null) {
      info.receivePort.close();
      info.errorPort.close();
      info.exitPort.close();
      _isolates.remove(name);
    }
    
    _errorController.add(IsolateError(
      isolateName: name,
      error: 'Isolate exited unexpectedly',
      stackTrace: null,
      type: IsolateErrorType.crashed,
    ));
  }

  /// Обработка таймаута изолята
  void _handleIsolateTimeout(String name, Duration timeout) {
    AppLogger.e('Isolate timeout: $name after ${timeout.inSeconds}s', 'IsolateHandler');
    
    _errorController.add(IsolateError(
      isolateName: name,
      error: 'Isolate timeout after ${timeout.inSeconds} seconds',
      stackTrace: null,
      type: IsolateErrorType.timeout,
    ));
    
    // Убиваем зависший изолят
    killIsolate(name);
  }

  /// Перезапустить изолят
  Future<void> _restartIsolate(String name) async {
    AppLogger.i('Restarting isolate: $name', 'IsolateHandler');
    killIsolate(name);
    // Логика перезапуска должна быть реализована в вызывающем коде
  }

  /// Убить изолят
  void killIsolate(String name) {
    final info = _isolates[name];
    if (info != null) {
      AppLogger.i('Killing isolate: $name', 'IsolateHandler');
      info.isolate.kill(priority: Isolate.immediate);
      info.receivePort.close();
      info.errorPort.close();
      info.exitPort.close();
      _isolates.remove(name);
    }
  }

  /// Убить все изоляты
  void killAll() {
    AppLogger.i('Killing all isolates', 'IsolateHandler');
    for (final name in _isolates.keys.toList()) {
      killIsolate(name);
    }
  }

  /// Получить статистику изолятов
  Map<String, dynamic> getStats() {
    return {
      'active_isolates': _isolates.length,
      'isolates': _isolates.map((name, info) => MapEntry(name, {
        'uptime_seconds': DateTime.now().difference(info.startTime).inSeconds,
        'start_time': info.startTime.toIso8601String(),
      })),
    };
  }

  void dispose() {
    killAll();
    _errorController.close();
  }
}

/// Информация об изоляте
class _IsolateInfo {
  final Isolate isolate;
  final ReceivePort receivePort;
  final ReceivePort errorPort;
  final ReceivePort exitPort;
  final DateTime startTime;

  _IsolateInfo({
    required this.isolate,
    required this.receivePort,
    required this.errorPort,
    required this.exitPort,
    required this.startTime,
  });
}

/// Ошибка изолята
class IsolateError {
  final String isolateName;
  final dynamic error;
  final dynamic stackTrace;
  final IsolateErrorType type;
  final DateTime timestamp;

  IsolateError({
    required this.isolateName,
    required this.error,
    required this.stackTrace,
    required this.type,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    return 'IsolateError{isolate: $isolateName, type: $type, error: $error}';
  }
}

/// Тип ошибки изолята
enum IsolateErrorType {
  spawnFailed,
  runtime,
  crashed,
  timeout,
}
