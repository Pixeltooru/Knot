import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_manager.dart';
import '../../core/utils/logger.dart';

/// Модель настроек уведомлений
class NotificationSettingsModel {
  final bool enableNotifications;
  final bool enableSound;
  final bool enableVibration;
  final bool enablePreview;
  final bool enableGroupNotifications;
  final String? notificationTone;
  final int? quietHoursStart;
  final int? quietHoursEnd;

  NotificationSettingsModel({
    this.enableNotifications = true,
    this.enableSound = true,
    this.enableVibration = true,
    this.enablePreview = true,
    this.enableGroupNotifications = true,
    this.notificationTone,
    this.quietHoursStart,
    this.quietHoursEnd,
  });

  factory NotificationSettingsModel.fromJson(Map<String, dynamic> json) {
    return NotificationSettingsModel(
      enableNotifications: json['enable_notifications'] == true,
      enableSound: json['enable_sound'] == true,
      enableVibration: json['enable_vibration'] == true,
      enablePreview: json['enable_preview'] == true,
      enableGroupNotifications: json['enable_group_notifications'] == true,
      notificationTone: json['notification_tone'] as String?,
      quietHoursStart: json['quiet_hours_start'] as int?,
      quietHoursEnd: json['quiet_hours_end'] as int?,
    );
  }

  NotificationSettingsModel copyWith({
    bool? enableNotifications,
    bool? enableSound,
    bool? enableVibration,
    bool? enablePreview,
    bool? enableGroupNotifications,
    String? notificationTone,
    int? quietHoursStart,
    int? quietHoursEnd,
  }) {
    return NotificationSettingsModel(
      enableNotifications: enableNotifications ?? this.enableNotifications,
      enableSound: enableSound ?? this.enableSound,
      enableVibration: enableVibration ?? this.enableVibration,
      enablePreview: enablePreview ?? this.enablePreview,
      enableGroupNotifications: enableGroupNotifications ?? this.enableGroupNotifications,
      notificationTone: notificationTone ?? this.notificationTone,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    );
  }
}

/// Состояние настроек уведомлений
class NotificationSettingsState {
  final NotificationSettingsModel settings;
  final bool isLoading;
  final String? error;

  NotificationSettingsState({
    required this.settings,
    this.isLoading = false,
    this.error,
  });

  NotificationSettingsState copyWith({
    NotificationSettingsModel? settings,
    bool? isLoading,
    String? error,
  }) {
    return NotificationSettingsState(
      settings: settings ?? this.settings,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Провайдер для управления настройками уведомлений через API
class NotificationSettingsApiNotifier extends StateNotifier<NotificationSettingsState> {
  NotificationSettingsApiNotifier()
      : super(NotificationSettingsState(
          settings: NotificationSettingsModel(),
        ));

  /// Загрузить настройки с сервера
  Future<void> loadSettings() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final response = await apiManager.notificationSettingsApi.getSettings();
      final settings = NotificationSettingsModel.fromJson(response);

      state = state.copyWith(
        settings: settings,
        isLoading: false,
      );

      AppLogger.i('Notification settings loaded', 'NotificationSettings');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load notification settings', 'NotificationSettings', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Обновить настройки на сервере
  Future<bool> updateSettings(NotificationSettingsModel newSettings) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.notificationSettingsApi.updateSettings(
        enableNotifications: newSettings.enableNotifications,
        enableSound: newSettings.enableSound,
        enableVibration: newSettings.enableVibration,
        enablePreview: newSettings.enablePreview,
        enableGroupNotifications: newSettings.enableGroupNotifications,
        notificationTone: newSettings.notificationTone,
        quietHoursStart: newSettings.quietHoursStart,
        quietHoursEnd: newSettings.quietHoursEnd,
      );

      state = state.copyWith(
        settings: newSettings,
        isLoading: false,
      );

      AppLogger.i('Notification settings updated', 'NotificationSettings');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update notification settings', 'NotificationSettings', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Отключить все уведомления
  Future<bool> disableAll() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.notificationSettingsApi.disableAll();

      final newSettings = state.settings.copyWith(
        enableNotifications: false,
        enableSound: false,
        enableVibration: false,
      );

      state = state.copyWith(
        settings: newSettings,
        isLoading: false,
      );

      AppLogger.i('All notifications disabled', 'NotificationSettings');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to disable all notifications', 'NotificationSettings', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Включить все уведомления
  Future<bool> enableAll() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.notificationSettingsApi.enableAll();

      final newSettings = state.settings.copyWith(
        enableNotifications: true,
        enableSound: true,
        enableVibration: true,
      );

      state = state.copyWith(
        settings: newSettings,
        isLoading: false,
      );

      AppLogger.i('All notifications enabled', 'NotificationSettings');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to enable all notifications', 'NotificationSettings', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Установить режим "Не беспокоить"
  Future<bool> setQuietHours(int startHour, int endHour) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.notificationSettingsApi.setQuietHours(
        startHour: startHour,
        endHour: endHour,
      );

      final newSettings = state.settings.copyWith(
        quietHoursStart: startHour,
        quietHoursEnd: endHour,
      );

      state = state.copyWith(
        settings: newSettings,
        isLoading: false,
      );

      AppLogger.i('Quiet hours set: $startHour:00 - $endHour:00', 'NotificationSettings');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set quiet hours', 'NotificationSettings', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Очистить ошибку
  void clearError() {
    state = state.copyWith(error: null);
  }
}

final notificationSettingsApiProvider =
    StateNotifierProvider<NotificationSettingsApiNotifier, NotificationSettingsState>((ref) {
  return NotificationSettingsApiNotifier();
});
