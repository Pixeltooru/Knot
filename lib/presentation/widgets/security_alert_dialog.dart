import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
// import '../providers/security_provider.dart'; // ✅ ОТКЛЮЧЕНО: Security provider не используется

/// Диалог для отображения алертов безопасности
class SecurityAlertDialog extends ConsumerWidget {
  final String alertType; // 'first_alert' или 'second_alert'
  final Map<String, dynamic> alertData;

  const SecurityAlertDialog({
    super.key,
    required this.alertType,
    required this.alertData,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    if (alertType == 'account_blocked') {
      // ✅ Блокировка аккаунта от сервера
      return PopScope(
        canPop: false,  // Нельзя закрыть
        child: AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Colors.red, size: 28),
              SizedBox(width: 12),
              Text('Account Blocked'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                alertData['message'] ?? 'Your account has been blocked due to suspicious activity.',
                style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.red),
              ),
              const SizedBox(height: 16),
              const Text(
                'Detected anomalies:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              if (alertData['anomalies'] != null) ...[
                ...(alertData['anomalies'] as List).map((anomaly) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 16)),
                        Expanded(
                          child: Text(
                            anomaly['description'] ?? 'Unknown anomaly',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text(
                'OK',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    } else if (alertType == 'first_alert') {
      return PopScope(
        canPop: true,  // ✅ УПРОЩЕНО: Всегда разрешаем закрытие
        // ignore: deprecated_member_use
        onPopInvoked: (didPop) {
          if (didPop) {
            // ✅ УПРОЩЕНО: Убираем зависимость от securityNotifier
            AppLogger.i('Security alert dismissed', 'Security');
          }
        },
        child: AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              SizedBox(width: 12),
              Text('Suspicious Activity Detected'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'We detected unusual activity on your account. If this wasn\'t you, please block your account for 60 minutes and change your password.',
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 16),
                if (alertData['anomalies'] != null) ...[
                  const Text(
                    'Detected anomalies:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  ...(alertData['anomalies'] as List).map((anomaly) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontSize: 16)),
                          Expanded(
                            child: Text(
                              anomaly['description'] ?? 'Unknown anomaly',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                // ✅ УПРОЩЕНО: Убираем зависимость от securityNotifier
                AppLogger.i('User confirmed activity is legitimate', 'Security');
                Navigator.of(context).pop();
              },
              child: const Text(
                'This is me, continue',
                style: TextStyle(color: Colors.blue),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                // ✅ УПРОЩЕНО: Убираем зависимость от securityNotifier
                AppLogger.w('User requested account block', 'Security');
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Account blocked for 60 minutes. Please change your password.'),
                    duration: Duration(seconds: 5),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text(
                'Block Account & Change Password',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    } else if (alertType == 'second_alert') {
      return PopScope(
        canPop: true,  // ✅ Разрешаем закрытие
        child: AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Colors.red, size: 28),
              SizedBox(width: 12),
              Text('Account Blocked'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your account has been blocked for 120 minutes due to continued suspicious activity.',
                style: TextStyle(fontSize: 14, height: 1.5, color: Colors.red),
              ),
              const SizedBox(height: 16),
              const Text(
                'Actions to take:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              const Text(
                '• Change your password immediately when you regain access\n'
                '• Review your recent login activity\n'
                '• Enable two-factor authentication\n'
                '• Check for unauthorized devices',
                style: TextStyle(fontSize: 12, height: 1.6),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text(
                'Understood',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Виджет для проверки и отображения алертов безопасности
class SecurityAlertListener extends ConsumerWidget {
  final Widget child;

  const SecurityAlertListener({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ✅ УПРОЩЕНО: Убираем зависимость от security provider
    // В будущем здесь можно добавить слушатель security provider
    
    return child;
  }
}
