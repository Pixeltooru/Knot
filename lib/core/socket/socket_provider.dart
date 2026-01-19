import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'socket_config.dart';
import 'socket_service.dart';
import 'socket_state.dart';

/// Провайдер конфигурации Socket.IO
final socketConfigProvider = Provider<SocketConfig>((ref) {
  // TODO: Получать конфигурацию из настроек приложения
  return SocketConfig.development();
});

/// Провайдер сервиса Socket.IO
final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService.instance;
  
  // Автоматическая инициализация при создании
  ref.onDispose(() {
    service.dispose();
  });
  
  return service;
});

/// Провайдер состояния Socket.IO
final socketStateProvider = StreamProvider<SocketState>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.stateStream;
});

/// Провайдер текущего состояния Socket.IO (синхронный)
final currentSocketStateProvider = Provider<SocketState>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.currentState;
});

/// Провайдер для входящих сообщений
final socketMessagesProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.messageStream;
});

/// Провайдер для событий сокета
final socketEventsProvider = StreamProvider<SocketEvent>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.eventStream;
});

/// Провайдер для проверки подключения
final isSocketConnectedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentSocketStateProvider);
  return state.isConnected;
});

/// Провайдер для проверки аутентификации
final isSocketAuthenticatedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentSocketStateProvider);
  return state.isAuthenticated;
});

/// Провайдер для проверки возможности отправки сообщений
final canSendSocketMessagesProvider = Provider<bool>((ref) {
  final state = ref.watch(currentSocketStateProvider);
  return state.canSendMessages;
});

/// Контроллер для управления Socket.IO
final socketControllerProvider = StateNotifierProvider<SocketController, AsyncValue<void>>((ref) {
  return SocketController(ref);
});

/// Контроллер для управления Socket.IO
class SocketController extends StateNotifier<AsyncValue<void>> {
  final Ref ref;
  
  SocketController(this.ref) : super(const AsyncData(null)) {
    _initialize();
  }
  
  /// Инициализация сокета
  Future<void> _initialize() async {
    final service = ref.read(socketServiceProvider);
    final config = ref.read(socketConfigProvider);
    
    await service.initialize(config);
  }
  
  /// Подключение к серверу
  Future<void> connect({String? token}) async {
    state = const AsyncLoading();
    
    try {
      final service = ref.read(socketServiceProvider);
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
      final service = ref.read(socketServiceProvider);
      await service.disconnect();
      state = const AsyncData(null);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
  
  /// Аутентификация
  Future<void> authenticate(String token, {String? userId}) async {
    state = const AsyncLoading();
    
    try {
      final service = ref.read(socketServiceProvider);
      await service.authenticate(token, userId: userId);
      state = const AsyncData(null);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
  
  /// Присоединение к комнате
  Future<void> joinRoom(String roomId) async {
    final service = ref.read(socketServiceProvider);
    await service.joinRoom(roomId);
  }
  
  /// Покидание комнаты
  Future<void> leaveRoom(String roomId) async {
    final service = ref.read(socketServiceProvider);
    await service.leaveRoom(roomId);
  }
  
  /// Отправка сообщения
  Future<void> sendMessage({
    required String chatId,
    required String message,
    String? messageType,
    Map<String, dynamic>? metadata,
  }) async {
    final service = ref.read(socketServiceProvider);
    await service.sendMessage(
      chatId: chatId,
      message: message,
      messageType: messageType,
      metadata: metadata,
    );
  }
  
  /// Отправка индикатора печати
  void sendTyping(String chatId, bool isTyping) {
    final service = ref.read(socketServiceProvider);
    service.sendTyping(chatId, isTyping);
  }
  
  /// Отправка произвольного события
  void emit(String event, [dynamic data]) {
    final service = ref.read(socketServiceProvider);
    service.emit(event, data);
  }
  
  /// Отправка события с подтверждением
  Future<dynamic> emitWithAck(String event, [dynamic data]) async {
    final service = ref.read(socketServiceProvider);
    return await service.emitWithAck(event, data);
  }
}