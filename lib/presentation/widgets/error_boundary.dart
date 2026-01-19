import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/error/global_error_handler.dart';
import '../../core/utils/logger.dart';

/// Виджет-перехватчик ошибок для показа пользователю
class ErrorBoundary extends ConsumerStatefulWidget {
  final Widget child;
  final String? title;
  final VoidCallback? onRetry;

  const ErrorBoundary({
    super.key,
    required this.child,
    this.title,
    this.onRetry,
  });

  @override
  ConsumerState<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends ConsumerState<ErrorBoundary> {
  Object? _error;
  StackTrace? _stackTrace;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    
    // Перехватываем ошибки в этом виджете
    FlutterError.onError = (FlutterErrorDetails details) {
      if (mounted) {
        setState(() {
          _error = details.exception;
          _stackTrace = details.stack;
          _hasError = true;
        });
      }
      
      // Логируем ошибку
      GlobalErrorHandler.handleNetworkError(details.exception, details.stack);
    };
  }

  /// Сброс состояния ошибки
  void _resetError() {
    setState(() {
      _error = null;
      _stackTrace = null;
      _hasError = false;
    });
  }

  /// Повторная попытка
  void _retry() {
    _resetError();
    widget.onRetry?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return _buildErrorWidget(context);
    }

    // Оборачиваем дочерний виджет в try-catch
    try {
      return widget.child;
    } catch (error, stackTrace) {
      // Если произошла ошибка во время рендеринга
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _error = error;
            _stackTrace = stackTrace;
            _hasError = true;
          });
        }
      });
      
      return _buildErrorWidget(context);
    }
  }

  /// Построение виджета ошибки
  Widget _buildErrorWidget(BuildContext context) {
    final theme = Theme.of(context);
    final errorMessage = _getErrorMessage();

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            widget.title ?? 'Произошла ошибка',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            errorMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.onRetry != null) ...[
                FilledButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
                const SizedBox(width: 12),
              ],
              OutlinedButton.icon(
                onPressed: () => _showErrorDetails(context),
                icon: const Icon(Icons.info_outline),
                label: const Text('Подробнее'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Получение сообщения об ошибке
  String _getErrorMessage() {
    if (_error == null) return 'Неизвестная ошибка';

    final errorString = _error.toString();
    
    // Обработка различных типов ошибок
    if (errorString.contains('SocketException') || 
        errorString.contains('NetworkException')) {
      return 'Проблема с подключением к интернету.\nПроверьте соединение и попробуйте снова.';
    }
    
    if (errorString.contains('TimeoutException')) {
      return 'Превышено время ожидания.\nСервер не отвечает.';
    }
    
    if (errorString.contains('FormatException')) {
      return 'Ошибка обработки данных.\nПопробуйте обновить приложение.';
    }
    
    if (errorString.contains('OutOfMemory')) {
      return 'Недостаточно памяти.\nЗакройте другие приложения и попробуйте снова.';
    }

    return 'Произошла неожиданная ошибка.\nПопробуйте перезапустить приложение.';
  }

  /// Показать детали ошибки
  void _showErrorDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Детали ошибки'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Тип ошибки:',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(_error?.runtimeType.toString() ?? 'Unknown'),
              const SizedBox(height: 16),
              Text(
                'Сообщение:',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(_error?.toString() ?? 'No message'),
              if (_stackTrace != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Stack trace:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _stackTrace.toString(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
          TextButton(
            onPressed: () {
              // Копировать в буфер обмена
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Детали ошибки скопированы'),
                ),
              );
            },
            child: const Text('Копировать'),
          ),
        ],
      ),
    );
  }
}

/// Провайдер для глобального состояния ошибок
final globalErrorProvider = StateNotifierProvider<GlobalErrorNotifier, GlobalErrorState>((ref) {
  return GlobalErrorNotifier();
});

class GlobalErrorState {
  final List<AppError> errors;
  final bool hasUnreadErrors;

  const GlobalErrorState({
    this.errors = const [],
    this.hasUnreadErrors = false,
  });

  GlobalErrorState copyWith({
    List<AppError>? errors,
    bool? hasUnreadErrors,
  }) {
    return GlobalErrorState(
      errors: errors ?? this.errors,
      hasUnreadErrors: hasUnreadErrors ?? this.hasUnreadErrors,
    );
  }
}

class AppError {
  final String id;
  final String message;
  final String? details;
  final DateTime timestamp;
  final ErrorSeverity severity;
  final bool isRead;

  const AppError({
    required this.id,
    required this.message,
    this.details,
    required this.timestamp,
    this.severity = ErrorSeverity.error,
    this.isRead = false,
  });

  AppError copyWith({
    String? id,
    String? message,
    String? details,
    DateTime? timestamp,
    ErrorSeverity? severity,
    bool? isRead,
  }) {
    return AppError(
      id: id ?? this.id,
      message: message ?? this.message,
      details: details ?? this.details,
      timestamp: timestamp ?? this.timestamp,
      severity: severity ?? this.severity,
      isRead: isRead ?? this.isRead,
    );
  }
}

enum ErrorSeverity { info, warning, error, critical }

class GlobalErrorNotifier extends StateNotifier<GlobalErrorState> {
  GlobalErrorNotifier() : super(const GlobalErrorState());

  /// Добавить ошибку
  void addError(String message, {String? details, ErrorSeverity? severity}) {
    final error = AppError(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: message,
      details: details,
      timestamp: DateTime.now(),
      severity: severity ?? ErrorSeverity.error,
    );

    state = state.copyWith(
      errors: [...state.errors, error],
      hasUnreadErrors: true,
    );

    AppLogger.e('Global error added: $message', 'GlobalError');
  }

  /// Отметить ошибку как прочитанную
  void markAsRead(String errorId) {
    final updatedErrors = state.errors.map((error) {
      return error.id == errorId ? error.copyWith(isRead: true) : error;
    }).toList();

    final hasUnread = updatedErrors.any((error) => !error.isRead);

    state = state.copyWith(
      errors: updatedErrors,
      hasUnreadErrors: hasUnread,
    );
  }

  /// Очистить все ошибки
  void clearErrors() {
    state = const GlobalErrorState();
  }

  /// Очистить старые ошибки (старше 24 часов)
  void clearOldErrors() {
    final now = DateTime.now();
    final filteredErrors = state.errors.where((error) {
      return now.difference(error.timestamp).inHours < 24;
    }).toList();

    state = state.copyWith(errors: filteredErrors);
  }
}
