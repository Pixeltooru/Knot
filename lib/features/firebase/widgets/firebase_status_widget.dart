import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/firebase_providers.dart';

/// Виджет для отображения статуса Firebase
class FirebaseStatusWidget extends ConsumerWidget {
  const FirebaseStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseInitialization = ref.watch(firebaseInitializationProvider);
    final analyticsState = ref.watch(firebaseAnalyticsNotifierProvider);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Firebase Status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            firebaseInitialization.when(
              data: (isInitialized) => Row(
                children: [
                  Icon(
                    isInitialized ? Icons.check_circle : Icons.error,
                    color: isInitialized ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isInitialized ? 'Firebase Initialized' : 'Firebase Failed',
                    style: TextStyle(
                      color: isInitialized ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
              loading: () => const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Initializing Firebase...'),
                ],
              ),
              error: (error, stack) => Row(
                children: [
                  const Icon(Icons.error, color: Colors.red),
                  const SizedBox(width: 8),
                  Text(
                    'Firebase Error: ${error.toString()}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ),
            ),
            if (analyticsState['lastEvent'] != null) ...[
              const SizedBox(height: 8),
              Text(
                'Last Event: ${analyticsState['lastEvent']}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            if (analyticsState['userId'] != null) ...[
              const SizedBox(height: 4),
              const Text(
                'User ID: Set',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Кнопка для тестирования Firebase Analytics
class FirebaseTestButton extends ConsumerWidget {
  const FirebaseTestButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () async {
        final analytics = ref.read(firebaseAnalyticsNotifierProvider.notifier);
        
        // Тестовое событие
        await analytics.logEvent('test_button_pressed', {
          'timestamp': DateTime.now().toIso8601String(),
          'screen': 'firebase_test',
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test event sent to Firebase Analytics'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: const Text('Test Firebase Analytics'),
    );
  }
}