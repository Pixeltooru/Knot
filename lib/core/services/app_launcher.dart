import 'dart:async';
import '../utils/logger.dart';

/// Статус сервиса
enum ServiceStatus {
  pending,      // Ожидает запуска
  initializing, // Инициализируется
  ready,        // Готов
  error,        // Ошибка
  stopped,      // Остановлен
}

/// Описание сервиса для запуска
class ServiceDescriptor {
  final String name;
  final int priority; // 0 = критический, 100 = низкий приоритет
  final Future<void> Function() initializer;
  final String? description;
  
  ServiceDescriptor({
    required this.name,
    required this.priority,
    required this.initializer,
    this.description,
  });
}

/// Результат инициализации сервиса
class ServiceInitResult {
  final String serviceName;
  final ServiceStatus status;
  final Duration duration;
  final String? error;
  final DateTime timestamp;
  
  ServiceInitResult({
    required this.serviceName,
    required this.status,
    required this.duration,
    this.error,
    required this.timestamp,
  });
  
  @override
  String toString() {
    final statusEmoji = {
      ServiceStatus.ready: '✅',
      ServiceStatus.error: '❌',
      ServiceStatus.initializing: '⏳',
      ServiceStatus.pending: '⏹️',
      ServiceStatus.stopped: '🛑',
    }[status] ?? '❓';
    
    return '$statusEmoji [$serviceName] ${duration.inMilliseconds}ms';
  }
}

/// Лаунчер приложения с распределенной инициализацией сервисов
class AppLauncher {
  static const String _logTag = 'AppLauncher';
  
  final List<ServiceDescriptor> _services = [];
  final Map<String, ServiceInitResult> _results = {};
  final List<String> _initOrder = [];
  
  bool _isInitialized = false;
  bool _isFastStartup = false;  // ✅ НОВОЕ: Флаг быстрого запуска
  bool _isCriticalPhaseComplete = false; // ✅ НОВОЕ: Критическая фаза завершена
  DateTime? _startTime;
  DateTime? _endTime;
  DateTime? _criticalPhaseEndTime; // ✅ НОВОЕ: Время завершения критической фазы
  
  // ✅ НОВОЕ: Группы сервисов по приоритетам
  static const int priorityCritical = 0;      // Критические (0-9): Logger, Storage, Auth
  static const int priorityCore = 10;         // Основные (10-19): API, Hive, Encryption
  static const int priorityBackground = 30;   // Фоновые (30-39): WebRTC, MHP2
  static const int priorityOptional = 40;     // Опциональные (40+): Firebase, Notifications
  
  /// ✅ НОВОЕ: Устанавливает флаг быстрого запуска (пробуждение из фона)
  void setFastStartup(bool isFast) {
    _isFastStartup = isFast;
    if (_isFastStartup) {
      AppLogger.i('🔄 [LAUNCHER] Fast startup mode enabled (waking up from background)', _logTag);
    }
  }
  
  /// Получает флаг быстрого запуска
  bool get isFastStartup => _isFastStartup;
  
  /// Регистрирует сервис для инициализации
  void registerService(ServiceDescriptor descriptor) {
    if (_isInitialized) {
      AppLogger.w('Cannot register service after initialization', _logTag);
      return;
    }
    
    _services.add(descriptor);
    // Убираем debug лог для уменьшения шума
    // AppLogger.d('📋 Registered service: ${descriptor.name} (priority: ${descriptor.priority})', _logTag);
  }
  
  /// Регистрирует несколько сервисов
  void registerServices(List<ServiceDescriptor> descriptors) {
    for (final descriptor in descriptors) {
      registerService(descriptor);
    }
  }
  
  /// ✅ НОВОЕ: Инициализирует только критические сервисы для быстрого запуска
  Future<void> initializeCriticalServices() async {
    if (_isCriticalPhaseComplete) {
      AppLogger.w('Critical services already initialized', _logTag);
      return;
    }
    
    _startTime = DateTime.now();
    AppLogger.lifecycle('🚀 [LAUNCHER] Starting CRITICAL services initialization...');
    
    // Получаем только критические сервисы (приоритет 0-9)
    final criticalServices = _services
        .where((s) => s.priority <= 9)
        .toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    
    // Убираем лишний лог
    // AppLogger.lifecycle('📊 [LAUNCHER] Critical services to initialize: ${criticalServices.length}');
    
    // Инициализируем критические сервисы последовательно
    for (final service in criticalServices) {
      await _initializeService(service);
    }
    
    _criticalPhaseEndTime = DateTime.now();
    _isCriticalPhaseComplete = true;
    
    final criticalDuration = _criticalPhaseEndTime!.difference(_startTime!);
    AppLogger.lifecycle('✅ [LAUNCHER] Critical phase complete in ${criticalDuration.inMilliseconds}ms');
    
    // Запускаем остальные сервисы в фоне
    _initializeBackgroundServices();
  }

  /// ✅ НОВОЕ: Инициализирует все сервисы (старый метод для совместимости)
  Future<void> initialize() async {
    if (_isInitialized) {
      AppLogger.w('AppLauncher already initialized', _logTag);
      return;
    }
    
    _startTime = DateTime.now();
    AppLogger.lifecycle('🚀 [LAUNCHER] Starting application initialization...');
    AppLogger.lifecycle('📊 [LAUNCHER] Total services to initialize: ${_services.length}');
    
    // Сортируем сервисы по приоритету (меньше = выше приоритет)
    final sortedServices = List<ServiceDescriptor>.from(_services)
      ..sort((a, b) => a.priority.compareTo(b.priority));
    
    // Инициализируем сервисы последовательно
    for (final service in sortedServices) {
      await _initializeService(service);
    }
    
    _endTime = DateTime.now();
    _isInitialized = true;
    
    _printSummary();
  }

  /// ✅ НОВОЕ: Инициализирует фоновые сервисы асинхронно
  void _initializeBackgroundServices() {
    // Запускаем в отдельном Future, чтобы не блокировать UI
    Future.microtask(() async {
      try {
        // Убираем лишний лог
        // AppLogger.lifecycle('🔄 [LAUNCHER] Starting background services initialization...');
        
        // Получаем все не критические сервисы
        final backgroundServices = _services
            .where((s) => s.priority > 9)
            .toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));
        
        // Убираем лишний лог
        // AppLogger.lifecycle('📊 [LAUNCHER] Background services to initialize: ${backgroundServices.length}');
        
        // Группируем сервисы для параллельной инициализации
        final coreServices = backgroundServices.where((s) => s.priority >= 10 && s.priority < 30).toList();
        final backgroundGroup = backgroundServices.where((s) => s.priority >= 30 && s.priority < 40).toList();
        final optionalServices = backgroundServices.where((s) => s.priority >= 40).toList();
        
        // Инициализируем основные сервисы последовательно
        for (final service in coreServices) {
          await _initializeService(service);
        }
        
        // Инициализируем фоновые сервисы параллельно
        if (backgroundGroup.isNotEmpty) {
          await Future.wait(
            backgroundGroup.map((service) => _initializeService(service)),
          );
        }
        
        // Инициализируем опциональные сервисы параллельно (могут падать)
        if (optionalServices.isNotEmpty) {
          await Future.wait(
            optionalServices.map((service) => _initializeServiceSafely(service)),
          );
        }
        
        _endTime = DateTime.now();
        _isInitialized = true;
        
        _printSummary();
        
      } catch (e, st) {
        AppLogger.e('❌ [LAUNCHER] Background initialization failed: $e', _logTag, e, st);
      }
    });
  }

  /// ✅ НОВОЕ: Безопасная инициализация сервиса (не падает при ошибке)
  Future<void> _initializeServiceSafely(ServiceDescriptor descriptor) async {
    try {
      await _initializeService(descriptor);
    } catch (e) {
      // Логируем ошибку, но не прерываем процесс
      AppLogger.w('⚠️ [LAUNCHER] Optional service ${descriptor.name} failed: $e', _logTag);
    }
  }
  
  /// Инициализирует один сервис
  Future<void> _initializeService(ServiceDescriptor descriptor) async {
    final startTime = DateTime.now();
    
    // Убираем лишний лог инициализации для уменьшения шума
    // AppLogger.lifecycle('⏳ [LAUNCHER] Initializing: ${descriptor.name}${descriptor.description != null ? ' - ${descriptor.description}' : ''}');
    
    try {
      await descriptor.initializer();
      
      final duration = DateTime.now().difference(startTime);
      final result = ServiceInitResult(
        serviceName: descriptor.name,
        status: ServiceStatus.ready,
        duration: duration,
        timestamp: DateTime.now(),
      );
      
      _results[descriptor.name] = result;
      _initOrder.add(descriptor.name);
      
      // Показываем только результат
      AppLogger.lifecycle('✅ [LAUNCHER] ${result.toString()}');
    } catch (e, st) {
      final duration = DateTime.now().difference(startTime);
      final result = ServiceInitResult(
        serviceName: descriptor.name,
        status: ServiceStatus.error,
        duration: duration,
        error: e.toString(),
        timestamp: DateTime.now(),
      );
      
      _results[descriptor.name] = result;
      _initOrder.add(descriptor.name);
      
      AppLogger.e(
        '❌ [LAUNCHER] Failed to initialize ${descriptor.name}: $e',
        _logTag,
        e,
        st,
      );
      
      // Не прерываем инициализацию, продолжаем с остальными сервисами
    }
  }
  
  /// Выводит итоговый отчет
  void _printSummary() {
    if (_startTime == null || _endTime == null) return;
    
    final totalDuration = _endTime!.difference(_startTime!);
    final successCount = _results.values.where((r) => r.status == ServiceStatus.ready).length;
    final errorCount = _results.values.where((r) => r.status == ServiceStatus.error).length;
    
    // ✅ НОВОЕ: Показываем время критической фазы
    String criticalPhaseInfo = '';
    if (_criticalPhaseEndTime != null && _startTime != null) {
      final criticalDuration = _criticalPhaseEndTime!.difference(_startTime!);
      criticalPhaseInfo = '\n   🚀 Critical phase: ${criticalDuration.inMilliseconds}ms';
    }
    
    // Упрощенный summary
    AppLogger.lifecycle('');
    AppLogger.lifecycle('🎉 [LAUNCHER] Application Initialization Complete');
    AppLogger.lifecycle('📊 Summary: ${_results.length} services, ✅ $successCount ready, ❌ $errorCount errors');
    AppLogger.lifecycle('⏱️  Total time: ${totalDuration.inSeconds}s ${totalDuration.inMilliseconds % 1000}ms$criticalPhaseInfo');
    AppLogger.lifecycle('');
  }
  
  /// Получает статус сервиса
  ServiceStatus? getServiceStatus(String serviceName) {
    return _results[serviceName]?.status;
  }
  
  /// Проверяет, готов ли сервис
  bool isServiceReady(String serviceName) {
    return getServiceStatus(serviceName) == ServiceStatus.ready;
  }
  
  /// Получает все результаты инициализации
  Map<String, ServiceInitResult> get results => Map.unmodifiable(_results);
  
  /// Проверяет, инициализирована ли система
  bool get isInitialized => _isInitialized;
  
  /// ✅ НОВОЕ: Проверяет, завершена ли критическая фаза
  bool get isCriticalPhaseComplete => _isCriticalPhaseComplete;
  
  /// ✅ НОВОЕ: Получает время критической фазы
  Duration? get criticalPhaseDuration {
    if (_startTime == null || _criticalPhaseEndTime == null) return null;
    return _criticalPhaseEndTime!.difference(_startTime!);
  }
  
  /// Получает общее время инициализации
  Duration? get totalDuration {
    if (_startTime == null || _endTime == null) return null;
    return _endTime!.difference(_startTime!);
  }
  
  /// ✅ НОВОЕ: Проверяет готовность для показа UI
  bool get isReadyForUI {
    // UI можно показывать после завершения критической фазы
    return _isCriticalPhaseComplete &&
           isServiceReady('AppLogger') &&
           isServiceReady('Storage') &&
           isServiceReady('AuthTokenManager');
  }
  
  /// ✅ НОВОЕ: Ждет завершения критической фазы
  Future<void> waitForCriticalServices() async {
    if (_isCriticalPhaseComplete) return;
    
    // Ждем с таймаутом
    const timeout = Duration(seconds: 5);
    final completer = Completer<void>();
    
    Timer? timer;
    timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (_isCriticalPhaseComplete) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });
    
    // Таймаут
    Timer(timeout, () {
      timer?.cancel();
      if (!completer.isCompleted) {
        completer.completeError(TimeoutException('Critical services timeout', timeout));
      }
    });
    
    return completer.future;
  }
}

/// Глобальный экземпляр лаунчера
final appLauncher = AppLauncher();
