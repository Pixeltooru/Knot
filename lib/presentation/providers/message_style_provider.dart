import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/storage_service.dart';
import '../../core/utils/logger.dart';
import 'storage_provider.dart';

/// 💬 Стили сообщений
enum MessageStyle {
  whatsapp,      // Классический WhatsApp стиль
  minimal,       // Минималистичный
  rounded,       // Скругленный
}

/// 💬 Расширение для MessageStyle
extension MessageStyleExt on MessageStyle {
  String get id {
    switch (this) {
      case MessageStyle.whatsapp:
        return 'whatsapp';
      case MessageStyle.minimal:
        return 'minimal';
      case MessageStyle.rounded:
        return 'rounded';
    }
  }

  String get displayName {
    switch (this) {
      case MessageStyle.whatsapp:
        return 'WhatsApp';
      case MessageStyle.minimal:
        return 'Минималистичный';
      case MessageStyle.rounded:
        return 'Скругленный';
    }
  }

  String get description {
    switch (this) {
      case MessageStyle.whatsapp:
        return 'Классический стиль как в WhatsApp';
      case MessageStyle.minimal:
        return 'Простой и чистый дизайн';
      case MessageStyle.rounded:
        return 'Мягкие и округлые пузыри';
    }
  }

  static MessageStyle fromId(String id) {
    switch (id) {
      case 'whatsapp':
        return MessageStyle.whatsapp;
      case 'minimal':
        return MessageStyle.minimal;
      case 'rounded':
        return MessageStyle.rounded;
      default:
        return MessageStyle.whatsapp;
    }
  }
}

/// 💬 Состояние стиля сообщений
class MessageStyleState {
  final MessageStyle style;
  final bool isLoading;
  final String? error;

  const MessageStyleState({
    this.style = MessageStyle.whatsapp,
    this.isLoading = false,
    this.error,
  });

  MessageStyleState copyWith({
    MessageStyle? style,
    bool? isLoading,
    String? error,
  }) {
    return MessageStyleState(
      style: style ?? this.style,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// 💬 Notifier для управления стилем сообщений
class MessageStyleNotifier extends StateNotifier<MessageStyleState> {
  final StorageServiceExtended _storage;
  static const String _styleKey = 'message_style';
  static const String _tag = 'MessageStyle';

  MessageStyleNotifier(this._storage) : super(const MessageStyleState()) {
    _initialize();
  }

  /// Инициализация
  Future<void> _initialize() async {
    try {
      state = state.copyWith(isLoading: true);

      // Загружаем сохраненный стиль
      final savedStyleId = await _storage.getData(_styleKey);
      final style = savedStyleId != null
          ? MessageStyleExt.fromId(savedStyleId)
          : MessageStyle.whatsapp;

      state = state.copyWith(
        style: style,
        isLoading: false,
      );

      AppLogger.d('✅ Message style loaded: ${style.displayName}', _tag);
    } catch (e) {
      AppLogger.e('Failed to load message style', _tag, e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Установить стиль сообщений
  Future<void> setMessageStyle(MessageStyle style) async {
    try {
      // Сохраняем в хранилище
      await _storage.saveData(_styleKey, style.id);

      state = state.copyWith(style: style);

      AppLogger.i('✅ Message style changed: ${style.displayName}', _tag);
    } catch (e) {
      AppLogger.e('Failed to set message style', _tag, e);
      state = state.copyWith(error: e.toString());
    }
  }
}

/// 💬 Provider для управления стилем сообщений
final messageStyleProvider =
    StateNotifierProvider<MessageStyleNotifier, MessageStyleState>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return MessageStyleNotifier(storage);
});

/// 💬 Provider для текущего стиля
final currentMessageStyleProvider = Provider<MessageStyle>((ref) {
  final styleState = ref.watch(messageStyleProvider);
  return styleState.style;
});
