import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../utils/logger.dart';

/// 🎵 Сервис уведомлений для музыкального плеера
/// Показывает уведомление с кнопками управления воспроизведением
class MusicNotificationService {
  static final MusicNotificationService _instance = MusicNotificationService._internal();
  factory MusicNotificationService() => _instance;
  MusicNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  
  // ID уведомления музыкального плеера
  static const int _musicNotificationId = 888;
  
  // Канал уведомлений для музыки
  static const String _channelId = 'music_player_channel';
  static const String _channelName = 'Музыкальный плеер';
  static const String _channelDescription = 'Уведомления музыкального плеера';

  // Method channel для взаимодействия с нативным кодом
  static const MethodChannel _channel = MethodChannel('ru.pixeltoo.mlo/music_player');

  bool _isInitialized = false;
  bool _isPlaying = false;
  String _currentTrack = '';
  String _currentArtist = '';

  // Callbacks для управления плеером
  VoidCallback? onPlayPause;
  VoidCallback? onNext;
  VoidCallback? onPrevious;
  VoidCallback? onStop;

  /// Инициализация сервиса уведомлений
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Настройки для Android
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      
      // Настройки для iOS
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationAction,
      );

      // Создаем канал уведомлений для Android
      if (Platform.isAndroid) {
        await _createNotificationChannel();
      }

      // Настраиваем обработчик нативных событий
      _channel.setMethodCallHandler(_handleMethodCall);

      _isInitialized = true;
      AppLogger.i('🎵 Music notification service initialized', 'MusicNotificationService');
    } catch (e) {
      AppLogger.e('🎵 Failed to initialize music notification service: $e', 'MusicNotificationService');
    }
  }

  /// Создание канала уведомлений для Android
  Future<void> _createNotificationChannel() async {
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.low, // Низкий приоритет, чтобы не мешать
      playSound: false,
      enableVibration: false,
      showBadge: false,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Обработка нажатий на уведомление
  void _onNotificationAction(NotificationResponse response) {
    final action = response.actionId;
    AppLogger.d('🎵 Notification action: $action', 'MusicNotificationService');

    switch (action) {
      case 'play_pause':
        onPlayPause?.call();
        break;
      case 'next':
        onNext?.call();
        break;
      case 'previous':
        onPrevious?.call();
        break;
      case 'stop':
        onStop?.call();
        hideNotification();
        break;
      default:
        // Нажатие на само уведомление - открываем приложение
        _openMusicScreen();
    }
  }

  /// Обработка вызовов из нативного кода
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onPlayPause':
        onPlayPause?.call();
        break;
      case 'onNext':
        onNext?.call();
        break;
      case 'onPrevious':
        onPrevious?.call();
        break;
      case 'onStop':
        onStop?.call();
        hideNotification();
        break;
    }
  }

  /// Открыть экран музыки через deep link
  void _openMusicScreen() {
    // Используем deep link для открытия музыкального экрана
    AppLogger.i('🎵 Opening music screen via deep link', 'MusicNotificationService');
    // Это будет обработано через app_links
  }

  /// Показать уведомление музыкального плеера
  Future<void> showNotification({
    required String track,
    required String artist,
    required bool isPlaying,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    _currentTrack = track;
    _currentArtist = artist;
    _isPlaying = isPlaying;

    try {
      // Кнопки управления
      final actions = <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'previous',
          '⏮️',
          showsUserInterface: false,
        ),
        AndroidNotificationAction(
          'play_pause',
          isPlaying ? '⏸️' : '▶️',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'next',
          '⏭️',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'stop',
          '✖️',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ];

      // Настройки уведомления для Android
      final androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true, // Постоянное уведомление
        autoCancel: false,
        showWhen: false,
        playSound: false,
        enableVibration: false,
        category: AndroidNotificationCategory.transport,
        visibility: NotificationVisibility.public,
        actions: actions,
        styleInformation: MediaStyleInformation(
          htmlFormatContent: true,
          htmlFormatTitle: true,
        ),
      );

      // Настройки для iOS
      const iosDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.show(
        _musicNotificationId,
        track.isNotEmpty ? track : 'YouTube Music',
        artist.isNotEmpty ? artist : 'Воспроизведение...',
        details,
        payload: 'mvp://music', // Deep link для открытия музыкального экрана
      );

      AppLogger.d('🎵 Music notification shown: $track - $artist', 'MusicNotificationService');
    } catch (e) {
      AppLogger.e('🎵 Failed to show music notification: $e', 'MusicNotificationService');
    }
  }

  /// Обновить состояние воспроизведения
  Future<void> updatePlayState(bool isPlaying) async {
    if (_currentTrack.isNotEmpty) {
      await showNotification(
        track: _currentTrack,
        artist: _currentArtist,
        isPlaying: isPlaying,
      );
    }
  }

  /// Скрыть уведомление
  Future<void> hideNotification() async {
    try {
      await _notifications.cancel(_musicNotificationId);
      _currentTrack = '';
      _currentArtist = '';
      _isPlaying = false;
      AppLogger.d('🎵 Music notification hidden', 'MusicNotificationService');
    } catch (e) {
      AppLogger.e('🎵 Failed to hide music notification: $e', 'MusicNotificationService');
    }
  }

  /// Получить текущее состояние
  bool get isPlaying => _isPlaying;
  String get currentTrack => _currentTrack;
  String get currentArtist => _currentArtist;
}