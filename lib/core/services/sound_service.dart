import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// ✅ КРИТИЧЕСКОЕ: Канал для проверки готовности плагина just_audio
const MethodChannel _justAudioChannel = MethodChannel('com.ryanheise.just_audio.methods');

/// Типы звуковых эффектов в приложении
enum SoundType {
  /// Звук при переходе приложения в скрытый режим
  appHidden,
  
  /// Звук при успешном создании сообщения в чате
  messageSent,
  
  /// Звук при получении нового сообщения в чате
  messageReceived,
  
  /// Звук при успешном подключении WebSocket
  wsConnected,
  
  /// Звук при успешной авторизации и завершении лоадера
  authSuccess,
}

/// Сервис для воспроизведения звуковых эффектов
/// 
/// Использует just_audio для воспроизведения mp3 файлов из assets.
/// Поддерживает включение/выключение звуков через настройки.
/// 
/// ✅ CROSS-PLATFORM: just_audio работает на всех платформах
/// (Android, iOS, macOS, Windows, Linux, Web)
class SoundService {
  static SoundService? _instance;
  static SoundService get instance => _instance ??= SoundService._();
  
  SoundService._();
  
  /// Плеер для воспроизведения звуков
  AudioPlayer? _player;
  
  /// Флаг включения звуков
  bool _soundsEnabled = true;
  
  /// Громкость звуков (0.0 - 1.0)
  double _volume = 0.7;
  
  /// Флаг успешной инициализации
  bool _isInitialized = false;
  
  /// Ключ для сохранения настройки звуков
  static const String _soundsEnabledKey = 'sounds_enabled';
  static const String _volumeKey = 'sounds_volume';
  
  /// Маппинг типов звуков на файлы
  static const Map<SoundType, String> _soundFiles = {
    SoundType.messageSent: 'assets/notification-2-269292.mp3',
    SoundType.messageReceived: 'assets/ui-pop-sound-316482.mp3',
  };
  
  /// Инициализация сервиса
  ///
  /// ✅ just_audio поддерживает все платформы без дополнительной настройки
  Future<void> initialize() async {
    try {
      // ✅ КРИТИЧЕСКОЕ: Убеждаемся что Flutter binding инициализирован
      WidgetsFlutterBinding.ensureInitialized();
      
      // Загружаем настройки
      final prefs = await SharedPreferences.getInstance();
      _soundsEnabled = prefs.getBool(_soundsEnabledKey) ?? true;
      _volume = prefs.getDouble(_volumeKey) ?? 0.7;
      
      // ✅ ИСПРАВЛЕНИЕ: Создаем плеер с обработкой ошибок и retry логикой
      await _initializePlayerWithRetry();
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to initialize SoundService', 'Sound', e, stackTrace);
      _isInitialized = false;
      _player = null;
    }
  }
  
  /// ✅ КРИТИЧЕСКОЕ: Проверяет готовность плагина just_audio
  /// Возвращает true если плагин зарегистрирован и готов к использованию
  Future<bool> _isPluginReady() async {
    try {
      // Пробуем вызвать простой метод для проверки регистрации плагина
      // Используем invokeMethod с пустым вызовом для проверки
      await _justAudioChannel.invokeMethod<void>('disposeAllPlayers');
      return true;
    } on MissingPluginException {
      // Плагин не зарегистрирован
      return false;
    } on PlatformException {
      // Плагин зарегистрирован, но вернул ошибку - это нормально
      return true;
    } catch (e) {
      // Любая другая ошибка - считаем что плагин не готов
      return false;
    }
  }
  
  /// ✅ НОВОЕ: Инициализация плеера с retry логикой для hot restart
  Future<void> _initializePlayerWithRetry({int maxRetries = 3}) async {
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        // ✅ КРИТИЧЕСКОЕ: Проверяем готовность плагина ПЕРЕД созданием AudioPlayer
        final pluginReady = await _isPluginReady();
        
        if (!pluginReady) {
          AppLogger.w('⚠️ just_audio plugin not ready (attempt $attempt/$maxRetries)', 'Sound');
          
          if (attempt < maxRetries) {
            // Ждем и пробуем снова
            await Future.delayed(Duration(milliseconds: 200 * attempt));
            continue;
          } else {
            // После всех попыток - работаем без звука
            AppLogger.w('⚠️ just_audio plugin not available, sounds disabled', 'Sound');
            _isInitialized = false;
            _player = null;
            return;
          }
        }
        
        // ✅ Плагин готов - создаем AudioPlayer в защищенной зоне
        await _createPlayerSafely();
        
        if (_player != null) {
          // Устанавливаем громкость
          await _player!.setVolume(_volume);
          _isInitialized = true;
          AppLogger.i('🔊 SoundService initialized (enabled: $_soundsEnabled, volume: $_volume)', 'Sound');
          return; // Успешно инициализировано
        }
        
      } on MissingPluginException catch (e) {
        // ✅ ИСПРАВЛЕНИЕ: Специальная обработка MissingPluginException
        AppLogger.w('⚠️ AudioPlayer plugin not ready (attempt $attempt/$maxRetries): ${e.message}', 'Sound');
        _player = null;
        
        if (attempt == maxRetries) {
          AppLogger.w('⚠️ AudioPlayer initialization failed after $maxRetries attempts, sounds disabled', 'Sound');
          _isInitialized = false;
        }
      } on PlatformException catch (e) {
        // ✅ ИСПРАВЛЕНИЕ: Обрабатываем ошибки инициализации плагина
        AppLogger.w('⚠️ Failed to initialize AudioPlayer (platform error): ${e.code} - ${e.message}', 'Sound');
        _isInitialized = false;
        _player = null;
        return; // Не пытаемся повторить при PlatformException
      } catch (e) {
        AppLogger.e('❌ Failed to initialize AudioPlayer (attempt $attempt)', 'Sound', e);
        _player = null;
        
        if (attempt == maxRetries) {
          _isInitialized = false;
        }
      }
    }
  }
  
  /// ✅ НОВОЕ: Создание AudioPlayer в защищенной зоне
  Future<void> _createPlayerSafely() async {
    final completer = Completer<void>();
    
    // Используем runZonedGuarded для перехвата асинхронных ошибок
    runZonedGuarded(() async {
      try {
        _player = AudioPlayer();
        completer.complete();
      } catch (e) {
        _player = null;
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      }
    }, (error, stack) {
      // Перехватываем асинхронные ошибки от just_audio
      AppLogger.w('⚠️ Async error creating AudioPlayer (ignored): $error', 'Sound');
      _player = null;
      if (!completer.isCompleted) {
        completer.complete(); // Завершаем без ошибки - просто без плеера
      }
    });
    
    try {
      await completer.future.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      AppLogger.w('⚠️ AudioPlayer creation timeout', 'Sound');
      _player = null;
    } catch (e) {
      AppLogger.w('⚠️ AudioPlayer creation error: $e', 'Sound');
      _player = null;
    }
  }
  
  /// Воспроизвести звук
  Future<void> play(SoundType type) async {
    if (!_isInitialized || _player == null) {
      AppLogger.d('🔇 Sound skipped (not initialized): $type', 'Sound');
      return;
    }
    
    if (!_soundsEnabled) {
      AppLogger.d('🔇 Sound disabled, skipping: $type', 'Sound');
      return;
    }
    
    try {
      final soundFile = _soundFiles[type];
      if (soundFile == null) {
        AppLogger.w('⚠️ Unknown sound type: $type', 'Sound');
        return;
      }
      
      // ✅ ИСПРАВЛЕНИЕ: Обрабатываем ошибки при воспроизведении
      try {
        // Воспроизводим звук из assets
        await _player!.setAsset(soundFile);
        await _player!.play();
        
        AppLogger.d('🔊 Playing sound: $type ($soundFile)', 'Sound');
      } on MissingPluginException catch (e) {
        // ✅ ИСПРАВЛЕНИЕ: Обрабатываем MissingPluginException при hot restart
        AppLogger.d('⚠️ MissingPluginException playing sound (ignored): ${e.message}', 'Sound');
        // Сбрасываем состояние - плагин не готов
        _isInitialized = false;
        _player = null;
      } on PlatformException catch (e) {
        AppLogger.d('⚠️ Platform error playing sound: ${e.code}', 'Sound');
      } catch (e) {
        AppLogger.e('❌ Failed to play sound: $type', 'Sound', e);
      }
    } catch (e) {
      AppLogger.e('❌ Unexpected error in play(): $type', 'Sound', e);
    }
  }
  
  /// Включить/выключить звуки
  Future<void> setSoundsEnabled(bool enabled) async {
    _soundsEnabled = enabled;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundsEnabledKey, enabled);
      AppLogger.i('🔊 Sounds ${enabled ? "enabled" : "disabled"}', 'Sound');
    } catch (e) {
      AppLogger.e('❌ Failed to save sounds setting', 'Sound', e);
    }
  }
  
  /// Установить громкость
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    
    try {
      if (_isInitialized && _player != null) {
        try {
          await _player!.setVolume(_volume);
        } on MissingPluginException catch (e) {
          // ✅ ИСПРАВЛЕНИЕ: Обрабатываем MissingPluginException при hot restart
          AppLogger.d('⚠️ MissingPluginException setting volume (ignored): ${e.message}', 'Sound');
          _isInitialized = false;
          _player = null;
        } on PlatformException catch (e) {
          AppLogger.d('⚠️ Platform error setting volume: ${e.code}', 'Sound');
        }
      }
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_volumeKey, _volume);
      AppLogger.d('🔊 Volume set to: $_volume', 'Sound');
    } catch (e) {
      AppLogger.e('❌ Failed to set volume', 'Sound', e);
    }
  }
  
  /// Получить текущее состояние звуков
  bool get soundsEnabled => _soundsEnabled;
  
  /// Получить текущую громкость
  double get volume => _volume;
  
  /// Проверить, инициализирован ли сервис
  bool get isInitialized => _isInitialized;
  
  /// Освободить ресурсы
  void dispose() {
    try {
      // ✅ ИСПРАВЛЕНИЕ: Проверяем что плеер инициализирован перед dispose
      if (!_isInitialized || _player == null) {
        AppLogger.d('🔊 SoundService not initialized, skipping dispose', 'Sound');
        _isInitialized = false;
        return;
      }
      
      // ✅ ИСПРАВЛЕНИЕ: Используем try-catch для каждого шага
      final playerToDispose = _player;
      _player = null;
      _isInitialized = false;
      
      try {
        playerToDispose?.dispose();
        AppLogger.d('🔊 SoundService disposed', 'Sound');
      } on MissingPluginException catch (e) {
        // ✅ ИСПРАВЛЕНИЕ: Обрабатываем MissingPluginException при hot restart
        AppLogger.d('🔊 SoundService dispose MissingPluginException (ignored): ${e.message}', 'Sound');
      } on PlatformException catch (e) {
        // ✅ ИСПРАВЛЕНИЕ: Обрабатываем PlatformException от just_audio
        AppLogger.d('🔊 SoundService dispose platform error (ignored): ${e.code} - ${e.message}', 'Sound');
      } catch (e) {
        AppLogger.d('🔊 SoundService dispose error (ignored): $e', 'Sound');
      }
    } catch (e) {
      AppLogger.d('🔊 SoundService dispose outer error (ignored): $e', 'Sound');
      _player = null;
      _isInitialized = false;
    }
  }
}

/// Глобальный экземпляр сервиса звуков
final soundService = SoundService.instance;
