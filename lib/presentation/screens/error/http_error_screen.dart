import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/auth_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../core/theme/flyer_theme.dart';

/// Модель HTTP ошибки с описанием
class HttpErrorInfo {
  final int statusCode;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final List<ErrorAction> actions;

  const HttpErrorInfo({
    required this.statusCode,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.actions,
  });

  /// Получить информацию об ошибке по коду
  static HttpErrorInfo fromStatusCode(int statusCode, {String? customMessage}) {
    switch (statusCode) {
      case 400:
        return HttpErrorInfo(
          statusCode: 400,
          title: 'Неверный запрос',
          description: customMessage ?? 'Сервер не смог обработать запрос из-за неправильных данных. Проверьте введённую информацию и попробуйте снова.',
          icon: Icons.error_outline,
          color: Colors.orange,
          actions: [ErrorAction.retry, ErrorAction.back],
        );
      
      case 401:
        return HttpErrorInfo(
          statusCode: 401,
          title: 'Требуется авторизация',
          description: customMessage ?? 'Ваша сессия истекла или токен недействителен. Пожалуйста, войдите в систему заново.',
          icon: Icons.lock_outline,
          color: Colors.red,
          actions: [ErrorAction.login, ErrorAction.ignore],
        );
      
      case 403:
        return HttpErrorInfo(
          statusCode: 403,
          title: 'Доступ запрещён',
          description: customMessage ?? 'У вас нет прав для выполнения этого действия. Обратитесь к администратору, если считаете это ошибкой.',
          icon: Icons.block,
          color: Colors.red.shade700,
          actions: [ErrorAction.back, ErrorAction.home],
        );
      
      case 404:
        return HttpErrorInfo(
          statusCode: 404,
          title: 'Не найдено',
          description: customMessage ?? 'Запрашиваемый ресурс не найден. Возможно, он был удалён или перемещён.',
          icon: Icons.search_off,
          color: Colors.blue,
          actions: [ErrorAction.back, ErrorAction.home],
        );
      
      case 408:
        return HttpErrorInfo(
          statusCode: 408,
          title: 'Превышено время ожидания',
          description: customMessage ?? 'Сервер не ответил вовремя. Проверьте подключение к интернету и попробуйте снова.',
          icon: Icons.access_time,
          color: Colors.orange,
          actions: [ErrorAction.retry, ErrorAction.back],
        );
      
      case 429:
        return HttpErrorInfo(
          statusCode: 429,
          title: 'Слишком много запросов',
          description: customMessage ?? 'Вы отправили слишком много запросов за короткое время. Пожалуйста, подождите немного и попробуйте снова.',
          icon: Icons.speed,
          color: Colors.amber,
          actions: [ErrorAction.back, ErrorAction.home],
        );
      
      case 500:
        return HttpErrorInfo(
          statusCode: 500,
          title: 'Ой, произошла ошибка!',
          description: customMessage ?? 'Произошла ошибка с нашей стороны. Пожалуйста, отправьте нам сообщение о проблеме.',
          icon: Icons.error_outline_rounded,
          color: FlyerTheme.error,
          actions: [ErrorAction.support, ErrorAction.retry, ErrorAction.home],
        );
      
      case 502:
        return HttpErrorInfo(
          statusCode: 502,
          title: 'Неверный шлюз',
          description: customMessage ?? 'Сервер получил неверный ответ от вышестоящего сервера. Попробуйте позже.',
          icon: Icons.cloud_off,
          color: Colors.red,
          actions: [ErrorAction.retry, ErrorAction.home],
        );
      
      case 503:
        return HttpErrorInfo(
          statusCode: 503,
          title: 'Сервис недоступен',
          description: customMessage ?? 'Сервер временно недоступен из-за перегрузки или технического обслуживания. Попробуйте позже.',
          icon: Icons.construction,
          color: Colors.orange,
          actions: [ErrorAction.retry, ErrorAction.home],
        );
      
      case 504:
        return HttpErrorInfo(
          statusCode: 504,
          title: 'Тайм-аут шлюза',
          description: customMessage ?? 'Сервер не получил своевременный ответ от вышестоящего сервера. Попробуйте позже.',
          icon: Icons.timer_off,
          color: Colors.orange,
          actions: [ErrorAction.retry, ErrorAction.home],
        );
      
      default:
        return HttpErrorInfo(
          statusCode: statusCode,
          title: 'Ошибка $statusCode',
          description: customMessage ?? 'Произошла неизвестная ошибка. Попробуйте повторить действие или обратитесь в поддержку.',
          icon: Icons.error,
          color: Colors.grey,
          actions: [ErrorAction.retry, ErrorAction.back, ErrorAction.home],
        );
    }
  }
}

/// Возможные действия при ошибке
enum ErrorAction {
  retry,    // Повторить запрос
  back,     // Вернуться назад
  home,     // На главную
  login,    // Войти
  ignore,   // Игнорировать
  support,  // Отправить email в поддержку
}

/// Отправить email в поддержку
Future<void> _sendSupportEmail(int statusCode, String? errorMessage) async {
  final subject = Uri.encodeComponent('Ошибка $statusCode - Knot Messenger');
  final body = Uri.encodeComponent(
    'Здравствуйте!\n\n'
    'При использовании приложения произошла ошибка:\n\n'
    'Код ошибки: $statusCode\n'
    'Сообщение: ${errorMessage ?? "Не указано"}\n\n'
    'Пожалуйста, помогите решить эту проблему.\n\n'
    'С уважением,'
  );
  
  final emailUrl = Uri.parse('mailto:pixeltooru@gmail.com?subject=$subject&body=$body');
  
  try {
    if (await canLaunchUrl(emailUrl)) {
      await launchUrl(emailUrl);
      AppLogger.i('Открыт email клиент для отправки в поддержку', 'HttpErrorScreen');
    } else {
      AppLogger.e('Не удалось открыть email клиент', 'HttpErrorScreen');
    }
  } catch (e) {
    AppLogger.e('Ошибка при открытии email', 'HttpErrorScreen', e);
  }
}

/// Экран отображения HTTP ошибок
class HttpErrorScreen extends ConsumerStatefulWidget {
  final int statusCode;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const HttpErrorScreen({
    super.key,
    required this.statusCode,
    this.errorMessage,
    this.onRetry,
  });

  @override
  ConsumerState<HttpErrorScreen> createState() => _HttpErrorScreenState();
}

class _HttpErrorScreenState extends ConsumerState<HttpErrorScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorInfo = HttpErrorInfo.fromStatusCode(
      widget.statusCode,
      customMessage: widget.errorMessage,
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text('Ошибка ${widget.statusCode}'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Убираем кнопку назад
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Иконка ошибки
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: errorInfo.color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    errorInfo.icon,
                    size: 80,
                    color: errorInfo.color,
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Код ошибки
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: errorInfo.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: errorInfo.color.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'HTTP ${errorInfo.statusCode}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: errorInfo.color,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Заголовок
                Text(
                  errorInfo.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 16),
                
                // Описание
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    errorInfo.description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Кнопки действий
                _buildActionButtons(context, errorInfo),
                
                const SizedBox(height: 24),
                
                // Дополнительная информация
                if (widget.errorMessage != null && widget.errorMessage != errorInfo.description)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Детали: ${widget.errorMessage}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, HttpErrorInfo errorInfo) {
    return Column(
      children: errorInfo.actions.map((action) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildActionButton(context, action),
        );
      }).toList(),
    );
  }

  Widget _buildActionButton(BuildContext context, ErrorAction action) {
    final theme = Theme.of(context);
    
    switch (action) {
      case ErrorAction.retry:
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isLoading ? null : _handleRetry,
            icon: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh),
            label: Text(_isLoading ? 'Повтор...' : 'Повторить попытку'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.colorScheme.primary,
            ),
          ),
        );
      
      case ErrorAction.login:
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isLoading ? null : _handleLogin,
            icon: const Icon(Icons.login),
            label: const Text('Войти заново'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.colorScheme.primary,
            ),
          ),
        );
      
      case ErrorAction.back:
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isLoading ? null : () => context.pop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Назад'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        );
      
      case ErrorAction.home:
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isLoading ? null : () {
              Navigator.of(context).pop(); // Закрываем диалог
              context.go('/home'); // Переходим на главную
            },
            icon: const Icon(Icons.home),
            label: const Text('На главную'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        );
      
      case ErrorAction.ignore:
        return SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: _isLoading ? null : () => context.pop(),
            icon: const Icon(Icons.close),
            label: const Text('Игнорировать'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        );
      
      case ErrorAction.support:
        // Для ошибки 500 делаем кнопку более заметной
        final isError500 = widget.statusCode == 500;
        return SizedBox(
          width: double.infinity,
          child: isError500
              ? FilledButton.icon(
                  onPressed: _isLoading ? null : _handleSupport,
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('Отправить сообщение'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: FlyerTheme.primaryBlue,
                  ),
                )
              : OutlinedButton.icon(
                  onPressed: _isLoading ? null : _handleSupport,
                  icon: const Icon(Icons.support_agent),
                  label: const Text('Связаться с поддержкой'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
        );
    }
  }

  void _handleRetry() async {
    if (widget.onRetry != null) {
      setState(() => _isLoading = true);
      
      try {
        widget.onRetry!();
        await Future.delayed(const Duration(milliseconds: 500));
        
        if (mounted && context.mounted) {
          context.pop();
        }
      } catch (e) {
        AppLogger.e('Retry failed', 'HttpErrorScreen', e);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    } else {
      // Просто закрываем экран
      if (context.mounted) {
        context.pop();
      }
    }
  }

  void _handleLogin() async {
    setState(() => _isLoading = true);
    
    try {
      AppLogger.i('User chose to re-login from error screen', 'HttpErrorScreen');
      
      // Очищаем сессию
      await ref.read(authProvider.notifier).logout();
      
      if (mounted && context.mounted) {
        Navigator.of(context).pop(); // Закрываем диалог
        context.go('/login');
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to logout from error screen', 'HttpErrorScreen', e, stackTrace);
      
      if (mounted && context.mounted) {
        Navigator.of(context).pop(); // Закрываем диалог
        context.go('/login');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleSupport() async {
    AppLogger.i('User requested support from error screen', 'HttpErrorScreen');
    
    if (!context.mounted) return;
    
    // Для ошибки 500 сразу открываем email
    if (widget.statusCode == 500) {
      await _sendSupportEmail(widget.statusCode, widget.errorMessage);
      return;
    }
    
    // Для других ошибок показываем диалог выбора способа связи
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.support_agent, color: Colors.blue),
            SizedBox(width: 12),
            Text('Связаться с поддержкой'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Выберите способ связи:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Email'),
              subtitle: const Text('pixeltooru@gmail.com'),
              onTap: () => Navigator.pop(context, 'email'),
            ),
            ListTile(
              leading: const Icon(Icons.telegram, color: Colors.blue),
              title: const Text('Telegram'),
              subtitle: const Text('@pixeltoo_support'),
              onTap: () => Navigator.pop(context, 'telegram'),
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.blue),
              title: const Text('Чат поддержки'),
              subtitle: const Text('Онлайн-чат в приложении'),
              onTap: () => Navigator.pop(context, 'chat'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
        ],
      ),
    );
    
    if (!mounted || !context.mounted) return;
    
    // Обрабатываем выбор пользователя
    switch (result) {
      case 'email':
        _openEmail();
        break;
      case 'telegram':
        _openTelegram();
        break;
      case 'chat':
        _openSupportChat();
        break;
    }
  }
  
  void _openEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@pixeltoo.ru',
      query: 'subject=Ошибка ${widget.statusCode}&body=Описание проблемы:\n${widget.errorMessage ?? ""}',
    );
    
    try {
      // Пытаемся открыть email клиент
      AppLogger.i('Opening email client: $emailUri', 'HttpErrorScreen');
      
      final ctx = context;
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: const Text('📧 Email: support@pixeltoo.ru'),
            action: SnackBarAction(
              label: 'Скопировать',
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: 'support@pixeltoo.ru'));
                AppLogger.i('Email copied to clipboard', 'HttpErrorScreen');
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Email скопирован в буфер обмена'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to open email client', 'HttpErrorScreen', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось открыть email клиент'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  void _openTelegram() {
    AppLogger.i('Opening Telegram support', 'HttpErrorScreen');
    
    final ctx = context;
    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: const Text('📱 Telegram: @pixeltoo_support'),
          action: SnackBarAction(
            label: 'Скопировать',
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: '@pixeltoo_support'));
              AppLogger.i('Telegram handle copied to clipboard', 'HttpErrorScreen');
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Telegram скопирован в буфер обмена'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }
  
  void _openSupportChat() {
    AppLogger.i('Opening support chat', 'HttpErrorScreen');
    
    if (context.mounted) {
      // Переходим в чат поддержки (если есть)
      context.go('/support-chat');
      
      // Или показываем сообщение, что функция в разработке
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('💬 Чат поддержки скоро будет доступен'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }
}
