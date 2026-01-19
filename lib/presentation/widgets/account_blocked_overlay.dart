import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../providers/account_security_provider.dart';

/// Оверлей для отображения блокировки аккаунта
class AccountBlockedOverlay extends ConsumerStatefulWidget {
  const AccountBlockedOverlay({super.key});

  @override
  ConsumerState<AccountBlockedOverlay> createState() => _AccountBlockedOverlayState();
}

class _AccountBlockedOverlayState extends ConsumerState<AccountBlockedOverlay> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(accountSecurityProvider);

    return statusAsync.when(
      data: (status) {
        if (!status.isBlocked) {
          return const SizedBox.shrink();
        }

        final remainingSeconds = status.remainingSeconds ?? 60;
        final message = status.blockReason == 'suspicious_activity_120min_block'
            ? '🚫 Account blocked for 120 minutes due to suspicious activity'
            : status.blockReason == 'suspicious_activity_30min_block'
                ? '🚫 Account blocked for 30 minutes due to suspicious activity'
                : '🚫 Your account has been blocked';

        return Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            alignment: Alignment.center,  // Явный alignment вместо directional
            children: [
              // Полупрозрачный фон
              Container(
                color: Colors.black.withValues(alpha: 0.7),
              ),
              // Центральный диалог
              Center(
                child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Иконка
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(40),
                            ),
                            child: const Icon(
                              Icons.lock_outline,
                              size: 40,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Заголовок
                          Text(
                            'Account Blocked',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),

                          // Сообщение
                          Text(
                            message,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[700],
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),

                          // Оставшееся время
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.orange.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              '⏱️ Remaining time: $remainingSeconds seconds',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.orange[700],
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Аномалии (если есть)
                          if (status.alerts.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Detected Anomalies:',
                                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red[700],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ...status.alerts.first.anomalies?.map((anomaly) {
                                    final description = anomaly['description'] as String? ?? 'Unknown anomaly';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('• ', style: TextStyle(color: Colors.red)),
                                          Expanded(
                                            child: Text(
                                              description,
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList() ?? [],
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // Рекомендации
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.blue.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recommendations:',
                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '• Change your password immediately\n'
                                  '• Review your active sessions\n'
                                  '• Enable two-factor authentication\n'
                                  '• Check your account activity',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[700],
                                    height: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Кнопка OK
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () {
                                AppLogger.d('User acknowledged account block', 'AccountBlocked');
                              },
                              child: const Text(
                                'I Understand',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, st) {
        AppLogger.e('Error loading account status', 'AccountBlocked', error);
        return const SizedBox.shrink();
      },
    );
  }
}
