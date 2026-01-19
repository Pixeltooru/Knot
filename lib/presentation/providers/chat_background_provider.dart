import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/chat_background_model.dart';
import '../../domain/services/storage_service.dart';
import '../../core/utils/logger.dart';
import 'storage_provider.dart';

/// 🎨 Состояние фонов чатов
class ChatBackgroundState {
  final List<ChatBackground> backgrounds;
  final String selectedBackgroundId;
  final bool isLoading;
  final String? error;

  const ChatBackgroundState({
    this.backgrounds = const [],
    this.selectedBackgroundId = 'gradient_1',
    this.isLoading = false,
    this.error,
  });

  ChatBackgroundState copyWith({
    List<ChatBackground>? backgrounds,
    String? selectedBackgroundId,
    bool? isLoading,
    String? error,
  }) {
    return ChatBackgroundState(
      backgrounds: backgrounds ?? this.backgrounds,
      selectedBackgroundId: selectedBackgroundId ?? this.selectedBackgroundId,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  /// Получить текущий выбранный фон
  ChatBackground? get selectedBackground {
    try {
      return backgrounds.firstWhere((bg) => bg.id == selectedBackgroundId);
    } catch (e) {
      return ChatBackgrounds.getDefault();
    }
  }
}

/// 🎨 Notifier для управления фонами чатов
class ChatBackgroundNotifier extends StateNotifier<ChatBackgroundState> {
  final StorageServiceExtended _storage;
  static const String _selectedBackgroundKey = 'selected_chat_background';
  static const String _tag = 'ChatBackground';

  ChatBackgroundNotifier(this._storage)
      : super(const ChatBackgroundState()) {
    _initialize();
  }

  /// Инициализация
  Future<void> _initialize() async {
    try {
      state = state.copyWith(isLoading: true);

      // Загружаем все встроенные фоны
      final allBackgrounds = ChatBackgrounds.getAll();

      // Загружаем выбранный фон из хранилища
      final savedBackgroundId = await _storage.getData(_selectedBackgroundKey);
      final selectedId = savedBackgroundId ?? 'gradient_1';

      state = state.copyWith(
        backgrounds: allBackgrounds,
        selectedBackgroundId: selectedId,
        isLoading: false,
      );

      AppLogger.d('✅ Chat backgrounds initialized', _tag);
    } catch (e) {
      AppLogger.e('Failed to initialize chat backgrounds', _tag, e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Выбрать фон
  Future<void> selectBackground(String backgroundId) async {
    try {
      // Проверяем что фон существует
      final background = state.backgrounds
          .firstWhere((bg) => bg.id == backgroundId);

      // Сохраняем в хранилище
      await _storage.saveData(_selectedBackgroundKey, backgroundId);

      state = state.copyWith(selectedBackgroundId: backgroundId);

      AppLogger.i('✅ Background selected: ${background.name}', _tag);
    } catch (e) {
      AppLogger.e('Failed to select background', _tag, e);
      state = state.copyWith(error: e.toString());
    }
  }

  /// Добавить в избранное
  Future<void> toggleFavorite(String backgroundId) async {
    try {
      final backgrounds = state.backgrounds.map((bg) {
        if (bg.id == backgroundId) {
          return bg.copyWith(isFavorite: !bg.isFavorite);
        }
        return bg;
      }).toList();

      state = state.copyWith(backgrounds: backgrounds);

      AppLogger.d('⭐ Background favorite toggled: $backgroundId', _tag);
    } catch (e) {
      AppLogger.e('Failed to toggle favorite', _tag, e);
    }
  }

  /// Получить избранные фоны
  List<ChatBackground> getFavorites() {
    return state.backgrounds.where((bg) => bg.isFavorite).toList();
  }

  /// Получить фоны по типу
  List<ChatBackground> getByType(String type) {
    return state.backgrounds.where((bg) => bg.type == type).toList();
  }

  /// Сбросить на фон по умолчанию
  Future<void> resetToDefault() async {
    try {
      await selectBackground('gradient_1');
      AppLogger.i('✅ Background reset to default', _tag);
    } catch (e) {
      AppLogger.e('Failed to reset background', _tag, e);
    }
  }
}

/// 🎨 Provider для управления фонами чатов
final chatBackgroundProvider =
    StateNotifierProvider<ChatBackgroundNotifier, ChatBackgroundState>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ChatBackgroundNotifier(storage);
});

/// 🎨 Provider для получения текущего фона
final currentChatBackgroundProvider =
    Provider<ChatBackground?>((ref) {
  final state = ref.watch(chatBackgroundProvider);
  return state.selectedBackground;
});

/// 🎨 Provider для получения фонов по типу
final chatBackgroundsByTypeProvider =
    Provider.family<List<ChatBackground>, String>((ref, type) {
  final notifier = ref.watch(chatBackgroundProvider.notifier);
  return notifier.getByType(type);
});

/// 🎨 Provider для получения избранных фонов
final favoriteChatBackgroundsProvider =
    Provider<List<ChatBackground>>((ref) {
  final notifier = ref.watch(chatBackgroundProvider.notifier);
  return notifier.getFavorites();
});
