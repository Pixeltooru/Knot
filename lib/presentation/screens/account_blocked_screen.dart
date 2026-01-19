import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/logger.dart';
import '../providers/auth_provider.dart';
import '../providers/account_security_provider.dart';

/// Экран блокировки аккаунта
class AccountBlockedScreen extends ConsumerWidget {
  const AccountBlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final securityState = ref.watch(accountSecurityProvider);
    
    return securityState.when(
      data: (status) {
        final remainingSeconds = status.remainingSeconds ?? 1800;
        final anomalies = status.alerts.map((a) => a.message).toList();
        
        final minutes = remainingSeconds ~/ 60;
        final seconds = remainingSeconds % 60;

        return _buildBlockedUI(context, ref, minutes, seconds, anomalies);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildBlockedUI(BuildContext context, WidgetRef ref, int minutes, int seconds, List<String> anomalies) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 48),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.red.shade900.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 80,
                      color: Colors.red.shade400,
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  Text(
                    'Аккаунт заблокирован',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  
                  Text(
                    'Осталось: $minutes мин $seconds сек',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  if (anomalies.isNotEmpty) ...[
                    Text(
                      'Причины:',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...anomalies.map((a) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '• $a',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    )),
                  ],
                  
                  const SizedBox(height: 32),
                  
                  ElevatedButton.icon(
                    onPressed: () async {
                      AppLogger.i('User logged out from blocked account screen', 'AccountBlocked');
                      await ref.read(authProvider.notifier).logout();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Выйти'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
