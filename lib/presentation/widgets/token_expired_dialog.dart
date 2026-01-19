import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/logger.dart';
import '../providers/auth_provider.dart';

/// Диалог для обработки устаревших токенов
class TokenExpiredDialog extends ConsumerStatefulWidget {
  const TokenExpiredDialog({
    super.key,
    required this.errorMessage,
    required this.errorCode,
  });
  final String errorMessage;
  final String errorCode;

  @override
  ConsumerState<TokenExpiredDialog> createState() => _TokenExpiredDialogState();
}

class _TokenExpiredDialogState extends ConsumerState<TokenExpiredDialog> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Предотвращаем закрытие диалога кнопкой "назад"
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text(
              'Сессия устарела',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Мы получили ответ от сервера:',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.errorMessage} | code=${widget.errorCode} |',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Выберите действие:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          // Кнопка "Игнорировать"
          TextButton(
            onPressed: _isLoading ? null : _onIgnore,
            child: Text(
              'Игнорировать',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
          const SizedBox(width: 8),
          // Кнопка "Войти"
          ElevatedButton(
            onPressed: _isLoading ? null : _onLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child:
                _isLoading
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                    : const Text(
                      'Войти',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  /// Обработчик кнопки "Игнорировать"
  void _onIgnore() {
    AppLogger.w('User chose to ignore token expiration', 'TokenExpiredDialog');

    // Просто закрываем диалог и возвращаемся к предыдущему экрану
    if (context.mounted) {
      context.pop();
    }
  }

  /// Обработчик кнопки "Войти"
  Future<void> _onLogin() async {
    try {
      final ctx = context;
      setState(() {
        _isLoading = true;
      });

      AppLogger.i(
        'User chose to re-login after token expiration',
        'TokenExpiredDialog',
      );

      // Очищаем текущую сессию
      await ref.read(authProvider.notifier).logout();

      if (ctx.mounted) {
        // Закрываем диалог
        ctx.pop();

        // Переходим на экран входа
        ctx.go('/login');
      }
    } catch (e, stackTrace) {
      AppLogger.e(
        'Failed to logout during token expiration handling',
        'TokenExpiredDialog',
        e,
        stackTrace,
      );

      final ctx = context;
      if (ctx.mounted) {
        // Показываем ошибку
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Ошибка при выходе: $e'),
            backgroundColor: Colors.red,
          ),
        );

        // Все равно переходим на логин
        ctx.go('/login');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

/// Показать диалог устаревшего токена
Future<void> showTokenExpiredDialog(
  BuildContext context, {
  required String errorMessage,
  required String errorCode,
}) async {
  if (!context.mounted) return;

  AppLogger.w(
    'Showing token expired dialog: $errorMessage (code: $errorCode)',
    'TokenExpiredDialog',
  );

  await showDialog<void>(
    context: context,
    barrierDismissible: false, // Нельзя закрыть нажатием вне диалога
    builder:
        (context) => TokenExpiredDialog(
          errorMessage: errorMessage,
          errorCode: errorCode,
        ),
  );
}
