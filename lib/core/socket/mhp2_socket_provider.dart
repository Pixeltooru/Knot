import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mhp2_socket_service.dart';
import 'socket_config.dart';
import 'socket_state.dart';

/// Провайдер конфигурации MHP2 Socket.IO
final mhp2SocketConfigProvider = Provider<SocketConfig>((ref) {
  // Получаем конфигурацию из настроек приложения
  return SocketConfig.development();
});

/// Провайдер сервиса MHP2 Socket.IO
final mhp2SocketServiceProvider = Provider<MHP2SocketService>((ref) {
  final service = MHP2SocketService.instance;

  // Автоматическая очистка при уничтожении
  ref.onDispose(() {
    service.dispose();
  });

  return service;
});

/// Провайдер состояния MHP2 Socket.IO
final mhp2SocketStateProvider = StreamProvider<SocketState>((ref) {
  final service = ref.watch(mhp2SocketServiceProvider);
  return service.stateStream;
});

/// Провайдер текущего состояния MHP2 Socket.IO (синхронный)
final currentMhp2SocketStateProvider = Provider<SocketState>((ref) {
  final service = ref.watch(mhp2SocketServiceProvider);
  return service.currentState;
});

/// Провайдер для входящих сообщений MHP2
final mhp2SocketMessagesProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(mhp2SocketServiceProvider);
  return service.messageStream;
});

/// Провайдер для событий MHP2 сокета
final mhp2SocketEventsProvider = StreamProvider<SocketEvent>((ref) {
  final service = ref.watch(mhp2SocketServiceProvider);
  return service.eventStream;
});

/// Провайдер для проверки подключения MHP2
final isMhp2SocketConnectedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.isConnected;
});

/// Провайдер для проверки аутентификации MHP2
final isMhp2SocketAuthenticatedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.isAuthenticated;
});

/// Провайдер для проверки возможности отправки сообщений MHP2
final canSendMhp2SocketMessagesProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.canSendMessages;
});

/// Контроллер для управления MHP2 Socket.IO
final mhp2SocketControllerProvider = StateNotifierProvider<MHP2SocketController, AsyncValue<void>>((ref) {
  return MHP2SocketController(ref);
});

/// Контроллер для управления MHP2 Socket.IO
class MHP2SocketController extends StateNotifier<AsyncValue<void>> {
  final Ref ref;

  MHP2SocketController(this.ref) : super(const AsyncData(null)) {
    _initialize();
  }

  /// Инициализация сокета
  Future<void> _initialize() async {
    final service = ref.read(mhp2SocketServiceProvider);
    final config = ref.read(mhp2SocketConfigProvider);

    await service.initialize(config);
  }

  /// Подключение к серверу
  Future<void> connect({String? token}) async {
    state = const AsyncLoading();

    try {
      final service = ref.read(mhp2SocketServiceProvider);
      await service.connect(token: token);
      state = const AsyncData(null);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }

  /// Отключение от сервера
  Future<void> disconnect() async {
    state = const AsyncLoading();

    try {
      final service = ref.read(mhp2SocketServiceProvider);
      await service.disconnect();
      state = const AsyncData(null);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }

  /// Аутентификация (автоматическая через connect)
  Future<void> authenticate(String token, {String? userId}) async {
    // В MHP2 аутентификация происходит автоматически при подключении
    // Этот метод оставлен для совместимости
    state = const AsyncData(null);
  }

  /// Отправка произвольного события
  void emit(String event, [dynamic data]) {
    final service = ref.read(mhp2SocketServiceProvider);
    service.emit(event, data);
  }
}