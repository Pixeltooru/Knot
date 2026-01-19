import 'dart:async';
import '../../core/utils/logger.dart';

/// Сервис для обработки deep links
/// Поддерживает схему mvp:// для приглашений и навигации
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  StreamSubscription<Uri?>? _linkSubscription;
  final StreamController<Uri> _linkController = StreamController<Uri>.broadcast();
  
  /// Stream для прослушивания deep links
  Stream<Uri> get linkStream => _linkController.stream;

  /// Инициализация обработки deep links
  Future<void> initialize() async {
    try {
      // Для uni_links когда будет добавлена зависимость
      AppLogger.i('Deep link service initialized', 'DeepLink');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize deep link service', 'DeepLink', e, stackTrace);
    }
  }

  /// Обработка входящей ссылки
  void handleLink(String link) {
    try {
      final uri = Uri.parse(link);
      AppLogger.i('Deep link received: $link', 'DeepLink');
      _linkController.add(uri);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to parse deep link', 'DeepLink', e, stackTrace);
    }
  }

  /// Парсинг deep link для приглашения
  /// Формат: mvp://invite?code={code}&chat_id={id}
  Map<String, String>? parseInviteLink(Uri uri) {
    if (uri.scheme != 'mvp' || uri.host != 'invite') {
      return null;
    }

    final code = uri.queryParameters['code'];
    final chatId = uri.queryParameters['chat_id'];

    if (code == null) {
      AppLogger.w('Invalid invite link: missing code', 'DeepLink');
      return null;
    }

    return {
      'code': code,
      if (chatId != null) 'chat_id': chatId,
    };
  }

  /// Парсинг deep link для чата
  /// Формат: mvp://chat/{id}
  String? parseChatLink(Uri uri) {
    if (uri.scheme != 'mvp' || uri.host != 'chat') {
      return null;
    }

    if (uri.pathSegments.isEmpty) {
      return null;
    }

    return uri.pathSegments.first;
  }

  /// Создание deep link для приглашения
  String createInviteLink(String code, {String? chatId}) {
    final params = {'code': code};
    if (chatId != null) {
      params['chat_id'] = chatId;
    }
    
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return 'mvp://invite?$query';
  }

  /// Создание deep link для чата
  String createChatLink(String chatId) {
    return 'mvp://chat/$chatId';
  }

  /// Очистка ресурсов
  void dispose() {
    _linkSubscription?.cancel();
    _linkController.close();
  }
}
