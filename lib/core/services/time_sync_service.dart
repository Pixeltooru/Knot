import 'package:dio/dio.dart';
import '../utils/logger.dart';

/// Сервис синхронизации времени между клиентом и сервером
/// 
/// Проблема: Если системное время на клиенте или сервере рассинхронизировано,
/// JWT токены могут быть отклонены с ошибкой "Токен из будущего".
/// 
/// Решение: Получить время сервера и вычислить смещение (offset).
/// Затем использовать скорректированное время при генерации JWT.
class TimeSyncService {
  static const String _tag = 'TimeSync';
  
  /// Смещение времени в секундах (server_time - client_time)
  /// Положительное значение = сервер впереди
  /// Отрицательное значение = клиент впереди
  static int _timeOffset = 0;
  
  /// Был ли выполнена синхронизация
  static bool _isSynced = false;
  
  /// Получить текущее смещение времени
  static int get timeOffset => _timeOffset;
  
  /// Проверить была ли синхронизация
  static bool get isSynced => _isSynced;
  
  /// Синхронизировать время с сервером
  /// 
  /// Возвращает true если синхронизация успешна
  static Future<bool> syncTime(Dio dio) async {
    try {
      AppLogger.i('🕐 [TIME_SYNC] Starting time synchronization...', _tag);
      
      // Получаем текущее время клиента (в секундах)
      final clientTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      // Запрашиваем время сервера
      final response = await dio.get('/time/sync');
      
      if (response.statusCode != 200) {
        AppLogger.w('⚠️ [TIME_SYNC] Server returned status ${response.statusCode}', _tag);
        return false;
      }
      
      final data = response.data as Map<String, dynamic>;
      final serverTime = data['unix_timestamp'] as int?;
      
      if (serverTime == null) {
        AppLogger.w('⚠️ [TIME_SYNC] Server did not return unix_timestamp', _tag);
        return false;
      }
      
      // Вычисляем смещение
      _timeOffset = serverTime - clientTime;
      _isSynced = true;
      
      AppLogger.i(
        '✅ [TIME_SYNC] Time synchronized successfully | '
        'client_time=$clientTime, server_time=$serverTime, offset=$_timeOffset seconds',
        _tag
      );
      
      // Если смещение больше 5 минут - логируем предупреждение
      if (_timeOffset.abs() > 300) {
        AppLogger.w(
          '⚠️ [TIME_SYNC] Large time offset detected: $_timeOffset seconds (${(_timeOffset / 60).toStringAsFixed(1)} minutes)',
          _tag
        );
      }
      
      return true;
    } catch (e) {
      AppLogger.e('❌ [TIME_SYNC] Failed to sync time: $e', _tag);
      return false;
    }
  }
  
  /// Получить скорректированное текущее время (в секундах)
  /// 
  /// Это время должно использоваться при генерации JWT токенов
  /// для синхронизации с сервером
  static int getCurrentTimeInSeconds() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now + _timeOffset;
  }
  
  /// Получить скорректированное текущее время как DateTime
  static DateTime getCurrentDateTime() {
    final seconds = getCurrentTimeInSeconds();
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
  }
  
  /// Сбросить синхронизацию
  static void reset() {
    _timeOffset = 0;
    _isSynced = false;
    AppLogger.d('🔄 [TIME_SYNC] Time sync reset', _tag);
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // ✅ НОВОЕ: Утилиты для конвертации времени
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Конвертировать время сервера (UTC) в локальное время пользователя
  ///
  /// Используется для отображения времени сообщений в UI
  ///
  /// [serverTime] - время с сервера в формате ISO 8601 или Unix timestamp
  /// Возвращает DateTime в локальной временной зоне
  static DateTime serverTimeToLocal(dynamic serverTime) {
    DateTime utcTime;
    
    if (serverTime is String) {
      // ISO 8601 формат: "2025-12-04T18:00:00.000000"
      utcTime = DateTime.parse(serverTime);
      if (!utcTime.isUtc) {
        utcTime = DateTime.utc(
          utcTime.year, utcTime.month, utcTime.day,
          utcTime.hour, utcTime.minute, utcTime.second, utcTime.millisecond
        );
      }
    } else if (serverTime is int) {
      // Unix timestamp в секундах или миллисекундах
      if (serverTime > 1000000000000) {
        // Миллисекунды
        utcTime = DateTime.fromMillisecondsSinceEpoch(serverTime, isUtc: true);
      } else {
        // Секунды
        utcTime = DateTime.fromMillisecondsSinceEpoch(serverTime * 1000, isUtc: true);
      }
    } else if (serverTime is DateTime) {
      utcTime = serverTime.isUtc ? serverTime : serverTime.toUtc();
    } else {
      AppLogger.w('⚠️ [TIME_SYNC] Unknown serverTime format: ${serverTime.runtimeType}', _tag);
      return DateTime.now();
    }
    
    // Конвертируем в локальное время
    return utcTime.toLocal();
  }
  
  /// Конвертировать локальное время в время сервера (UTC)
  ///
  /// Используется при отправке сообщений на сервер
  ///
  /// [localTime] - локальное время пользователя
  /// Возвращает DateTime в UTC
  static DateTime localTimeToServer(DateTime localTime) {
    if (localTime.isUtc) {
      return localTime;
    }
    return localTime.toUtc();
  }
  
  /// Получить Unix timestamp для сервера (в секундах, UTC)
  ///
  /// Используется при отправке сообщений
  static int localTimeToServerTimestamp(DateTime localTime) {
    final utc = localTimeToServer(localTime);
    return utc.millisecondsSinceEpoch ~/ 1000;
  }
  
  /// Форматировать время сервера для отображения
  ///
  /// [serverTime] - время с сервера
  /// [format] - формат отображения: 'time', 'date', 'datetime', 'relative'
  static String formatServerTime(dynamic serverTime, {String format = 'time'}) {
    final local = serverTimeToLocal(serverTime);
    final now = DateTime.now();
    
    switch (format) {
      case 'time':
        // Только время: "18:30"
        return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        
      case 'date':
        // Только дата: "04.12.2025"
        return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year}';
        
      case 'datetime':
        // Дата и время: "04.12.2025 18:30"
        return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year} '
               '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        
      case 'relative':
        // Относительное время: "сейчас", "5 мин назад", "вчера", "04.12"
        final diff = now.difference(local);
        
        if (diff.inSeconds < 60) {
          return 'сейчас';
        } else if (diff.inMinutes < 60) {
          return '${diff.inMinutes} мин назад';
        } else if (diff.inHours < 24 && local.day == now.day) {
          return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        } else if (diff.inHours < 48 && local.day == now.day - 1) {
          return 'вчера';
        } else if (diff.inDays < 7) {
          final weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
          return weekdays[local.weekday - 1];
        } else {
          return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}';
        }
        
      default:
        return formatServerTime(serverTime, format: 'time');
    }
  }
  
  /// Проверить, является ли время сервера "сегодня" в локальной зоне
  static bool isToday(dynamic serverTime) {
    final local = serverTimeToLocal(serverTime);
    final now = DateTime.now();
    return local.year == now.year && local.month == now.month && local.day == now.day;
  }
  
  /// Проверить, является ли время сервера "вчера" в локальной зоне
  static bool isYesterday(dynamic serverTime) {
    final local = serverTimeToLocal(serverTime);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return local.year == yesterday.year && local.month == yesterday.month && local.day == yesterday.day;
  }
  
  /// Получить разницу между временем сервера и текущим временем
  ///
  /// Возвращает Duration (положительный = в прошлом, отрицательный = в будущем)
  static Duration getTimeDifference(dynamic serverTime) {
    final local = serverTimeToLocal(serverTime);
    return DateTime.now().difference(local);
  }
  
  /// Создать timestamp для отправки на сервер (текущее время в UTC)
  static int createServerTimestamp() {
    return DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
  }
  
  /// Создать ISO 8601 строку для отправки на сервер (текущее время в UTC)
  static String createServerIsoString() {
    return DateTime.now().toUtc().toIso8601String();
  }
}
