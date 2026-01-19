import '../utils/logger.dart';
import 'api_core.dart';

/// API для управления настройками уведомлений
class NotificationSettingsApi {
  static const String _tag = 'NotificationSettingsApi';
  
  final ApiCore _apiCore;

  NotificationSettingsApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Получить текущие настройки уведомлений
  Future<Map<String, dynamic>> getSettings() async {
    try {
      AppLogger.d('⚙️ Fetching notification settings', _tag);
      
      final response = await _apiCore.get(
        path: '/settings/notifications',
      );

      AppLogger.i('✅ Notification settings fetched', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error fetching notification settings: $e', _tag);
      rethrow;
    }
  }

  /// Обновить настройки уведомлений
  Future<Map<String, dynamic>> updateSettings({
    bool? enableNotifications,
    bool? enableSound,
    bool? enableVibration,
    bool? enablePreview,
    bool? enableGroupNotifications,
    String? notificationTone,
    int? quietHoursStart,
    int? quietHoursEnd,
  }) async {
    try {
      AppLogger.d('⚙️ Updating notification settings', _tag);
      
      final data = <String, dynamic>{};
      if (enableNotifications != null) data['enable_notifications'] = enableNotifications;
      if (enableSound != null) data['enable_sound'] = enableSound;
      if (enableVibration != null) data['enable_vibration'] = enableVibration;
      if (enablePreview != null) data['enable_preview'] = enablePreview;
      if (enableGroupNotifications != null) data['enable_group_notifications'] = enableGroupNotifications;
      if (notificationTone != null) data['notification_tone'] = notificationTone;
      if (quietHoursStart != null) data['quiet_hours_start'] = quietHoursStart;
      if (quietHoursEnd != null) data['quiet_hours_end'] = quietHoursEnd;
      
      final response = await _apiCore.put(
        path: '/settings/notifications',
        data: data,
      );

      AppLogger.i('✅ Notification settings updated', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error updating notification settings: $e', _tag);
      rethrow;
    }
  }

  /// Отключить все уведомления
  Future<Map<String, dynamic>> disableAll() async {
    try {
      AppLogger.d('🔇 Disabling all notifications', _tag);
      
      return await updateSettings(
        enableNotifications: false,
        enableSound: false,
        enableVibration: false,
      );
    } catch (e) {
      AppLogger.e('Error disabling all notifications: $e', _tag);
      rethrow;
    }
  }

  /// Включить все уведомления
  Future<Map<String, dynamic>> enableAll() async {
    try {
      AppLogger.d('🔔 Enabling all notifications', _tag);
      
      return await updateSettings(
        enableNotifications: true,
        enableSound: true,
        enableVibration: true,
      );
    } catch (e) {
      AppLogger.e('Error enabling all notifications: $e', _tag);
      rethrow;
    }
  }

  /// Установить режим "Не беспокоить"
  Future<Map<String, dynamic>> setQuietHours({
    required int startHour,
    required int endHour,
  }) async {
    try {
      AppLogger.d('🌙 Setting quiet hours: $startHour:00 - $endHour:00', _tag);
      
      return await updateSettings(
        quietHoursStart: startHour,
        quietHoursEnd: endHour,
      );
    } catch (e) {
      AppLogger.e('Error setting quiet hours: $e', _tag);
      rethrow;
    }
  }
}
