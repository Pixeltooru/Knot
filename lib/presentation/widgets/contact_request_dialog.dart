import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../../core/api/api.dart';

/// Модель запроса на добавление в контакты
class ContactRequest {
  final String id;
  final String fromUserId;
  final String fromUserName;
  final String? fromUserNickname;
  final DateTime timestamp;
  final String? message;

  ContactRequest({
    required this.id,
    required this.fromUserId,
    required this.fromUserName,
    this.fromUserNickname,
    required this.timestamp,
    this.message,
  });

  factory ContactRequest.fromJson(Map<String, dynamic> json) {
    return ContactRequest(
      id: json['id'] ?? json['request_id'] ?? '',
      fromUserId: json['from_user_id'] ?? json['from'] ?? '',
      fromUserName: json['from_user_name'] ?? json['name'] ?? 'Unknown',
      fromUserNickname: json['from_user_nickname'] ?? json['nickname'],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      message: json['message'],
    );
  }
}

/// Provider для запросов на добавление в контакты
final contactRequestsProvider = StateNotifierProvider<ContactRequestsNotifier, List<ContactRequest>>((ref) {
  return ContactRequestsNotifier();
});

class ContactRequestsNotifier extends StateNotifier<List<ContactRequest>> {
  ContactRequestsNotifier() : super([]) {
    // Загрузка запросов будет активирована когда API эндпоинт будет готов
    // loadRequests();
  }

  /// Загрузить запросы на добавление в контакты
  Future<void> loadRequests() async {
    try {
      AppLogger.i('Loading contact requests...', 'ContactRequests');
      
      final response = await apiManager.apiCore.dio.get('/contacts/requests');
      
      final requestsList = response.data['requests'] as List<dynamic>? ??
                          response.data['data'] as List<dynamic>? ??
                          (response.data is List ? response.data as List<dynamic> : []);
      
      final requests = requestsList
          .map((r) => ContactRequest.fromJson(r as Map<String, dynamic>))
          .toList();
      
      state = requests;
      AppLogger.i('✅ Loaded ${requests.length} contact requests', 'ContactRequests');
    } catch (e) {
      AppLogger.e('Failed to load contact requests', 'ContactRequests', e);
      // При ошибке не очищаем текущее состояние
    }
  }

  /// Принять запрос на добавление в контакты
  Future<bool> acceptRequest(String requestId) async {
    try {
      AppLogger.i('Accepting contact request: $requestId', 'ContactRequests');
      
      await apiManager.apiCore.dio.post(
        '/contacts/requests/$requestId/accept',
      );
      
      state = state.where((r) => r.id != requestId).toList();
      AppLogger.i('✅ Accepted contact request: $requestId', 'ContactRequests');
      return true;
    } catch (e) {
      AppLogger.e('Failed to accept contact request', 'ContactRequests', e);
      
      // Fallback: пробуем альтернативный эндпоинт
      try {
        await apiManager.apiCore.dio.post(
          '/confirm_subscribe',
          data: {'target_id': requestId},
        );
        state = state.where((r) => r.id != requestId).toList();
        AppLogger.i('✅ Accepted contact request via fallback: $requestId', 'ContactRequests');
        return true;
      } catch (e2) {
        AppLogger.e('Fallback also failed', 'ContactRequests', e2);
        return false;
      }
    }
  }

  /// Отклонить запрос на добавление в контакты
  Future<bool> rejectRequest(String requestId) async {
    try {
      AppLogger.i('Rejecting contact request: $requestId', 'ContactRequests');
      
      await apiManager.apiCore.dio.post(
        '/contacts/requests/$requestId/reject',
      );
      
      state = state.where((r) => r.id != requestId).toList();
      AppLogger.i('✅ Rejected contact request: $requestId', 'ContactRequests');
      return true;
    } catch (e) {
      AppLogger.e('Failed to reject contact request', 'ContactRequests', e);
      
      // Fallback: пробуем альтернативный эндпоинт
      try {
        await apiManager.apiCore.dio.post(
          '/reject_subscribe',
          data: {'target_id': requestId},
        );
        state = state.where((r) => r.id != requestId).toList();
        AppLogger.i('✅ Rejected contact request via fallback: $requestId', 'ContactRequests');
        return true;
      } catch (e2) {
        AppLogger.e('Fallback also failed', 'ContactRequests', e2);
        return false;
      }
    }
  }

  /// Добавить новый запрос (для WebSocket)
  void addRequest(ContactRequest request) {
    if (!state.any((r) => r.id == request.id)) {
      state = [...state, request];
    }
  }
}

/// Диалог запроса на добавление в контакты
class ContactRequestDialog extends ConsumerWidget {
  final ContactRequest request;

  const ContactRequestDialog({
    super.key,
    required this.request,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_add,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Запрос на добавление',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              request.fromUserNickname ?? request.fromUserName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            if (request.message != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.message!,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final success = await ref
                          .read(contactRequestsProvider.notifier)
                          .rejectRequest(request.id);
                      
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Запрос отклонён')),
                          );
                        }
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    child: const Text('Отклонить'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final success = await ref
                          .read(contactRequestsProvider.notifier)
                          .acceptRequest(request.id);
                      
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Контакт добавлен')),
                          );
                        }
                      }
                    },
                    child: const Text('Принять'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Виджет-слушатель для автоматического показа диалога
class ContactRequestListener extends ConsumerStatefulWidget {
  final Widget child;

  const ContactRequestListener({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<ContactRequestListener> createState() =>
      _ContactRequestListenerState();
}

class _ContactRequestListenerState
    extends ConsumerState<ContactRequestListener> {
  final Set<String> _shownRequests = {};

  @override
  Widget build(BuildContext context) {
    ref.listen<List<ContactRequest>>(contactRequestsProvider, (previous, next) {
      // Показываем диалог для новых запросов
      for (final request in next) {
        if (!_shownRequests.contains(request.id) && mounted) {
          _shownRequests.add(request.id);
          
          // Показываем диалог после небольшой задержки
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => ContactRequestDialog(request: request),
              );
            }
          });
        }
      }
    });

    return widget.child;
  }
}
