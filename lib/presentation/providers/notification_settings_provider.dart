import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';

/// Настройки уведомлений
class NotificationSettings {
  final bool messageNotifications;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool showPreview;
  final bool inAppNotifications;
  final bool callNotifications;
  final bool groupNotifications;
  final bool contactRequestNotifications;
  final bool systemNotifications;
  final bool doNotDisturb;
  final String notificationSound;
  final int doNotDisturbStart; // Час начала (0-23)
  final int doNotDisturbEnd; // Час окончания (0-23)

  const NotificationSettings({
    this.messageNotifications = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.showPreview = true,
    this.inAppNotifications = true,
    this.callNotifications = true,
    this.groupNotifications = true,
    this.contactRequestNotifications = true,
    this.systemNotifications = true,
    this.doNotDisturb = false,
    this.notificationSound = 'default',
    this.doNotDisturbStart = 22, // 22:00
    this.doNotDisturbEnd = 8, // 8:00
  });

  NotificationSettings copyWith({
    bool? messageNotifications,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? showPreview,
    bool? inAppNotifications,
    bool? callNotifications,
    bool? groupNotifications,
    bool? contactRequestNotifications,
    bool? systemNotifications,
    bool? doNotDisturb,
    String? notificationSound,
    int? doNotDisturbStart,
    int? doNotDisturbEnd,
  }) {
    return NotificationSettings(
      messageNotifications: messageNotifications ?? this.messageNotifications,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      showPreview: showPreview ?? this.showPreview,
      inAppNotifications: inAppNotifications ?? this.inAppNotifications,
      callNotifications: callNotifications ?? this.callNotifications,
      groupNotifications: groupNotifications ?? this.groupNotifications,
      contactRequestNotifications: contactRequestNotifications ?? this.contactRequestNotifications,
      systemNotifications: systemNotifications ?? this.systemNotifications,
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      notificationSound: notificationSound ?? this.notificationSound,
      doNotDisturbStart: doNotDisturbStart ?? this.doNotDisturbStart,
      doNotDisturbEnd: doNotDisturbEnd ?? this.doNotDisturbEnd,
    );
  }

  /// Проверить, активен ли режим "Не беспокоить" в данный момент
  bool get isInDoNotDisturbMode {
    if (!doNotDisturb) return false;
    
    final now = DateTime.now();
    final currentHour = now.hour;
    
    // Если начало меньше конца (например, 8:00 - 22:00)
    if (doNotDisturbStart < doNotDisturbEnd) {
      return currentHour >= doNotDisturbStart && currentHour < doNotDisturbEnd;
    } else {
      // Если период переходит через полночь (например, 22:00 - 8:00)
      return currentHour >= doNotDisturbStart || currentHour < doNotDisturbEnd;
    }
  }

  /// Должно ли показываться уведомление о сообщении
  bool shouldShowMessageNotification({bool isGroup = false}) {
    if (isInDoNotDisturbMode) return false;
    if (!messageNotifications) return false;
    if (isGroup && !groupNotifications) return false;
    return true;
  }

  /// Должно ли показываться уведомление о звонке
  bool shouldShowCallNotification() {
    if (isInDoNotDisturbMode) return false;
    return callNotifications;
  }

  /// Должно ли показываться уведомление о контакте
  bool shouldShowContactNotification() {
    if (isInDoNotDisturbMode) return false;
    return contactRequestNotifications;
  }

  /// Должно ли показываться системное уведомление
  bool shouldShowSystemNotification() {
    return systemNotifications;
  }
}

/// Провайдер настроек уведомлений
class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  NotificationSettingsNotifier() : super(const NotificationSettings()) {
    _loadSettings();
  }

  /// Загрузить настройки
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      state = NotificationSettings(
        messageNotifications: prefs.getBool('notif_message') ?? true,
        soundEnabled: prefs.getBool('notif_sound') ?? true,
        vibrationEnabled: prefs.getBool('notif_vibration') ?? true,
        showPreview: prefs.getBool('notif_preview') ?? true,
        inAppNotifications: prefs.getBool('notif_in_app') ?? true,
        callNotifications: prefs.getBool('notif_call') ?? true,
        groupNotifications: prefs.getBool('notif_group') ?? true,
        contactRequestNotifications: prefs.getBool('notif_contact') ?? true,
        systemNotifications: prefs.getBool('notif_system') ?? true,
        doNotDisturb: prefs.getBool('notif_dnd') ?? false,
        notificationSound: prefs.getString('notif_sound_type') ?? 'default',
        doNotDisturbStart: prefs.getInt('notif_dnd_start') ?? 22,
        doNotDisturbEnd: prefs.getInt('notif_dnd_end') ?? 8,
      );

      AppLogger.i('Notification settings loaded', 'NotifSettings');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load notification settings', 'NotifSettings', e, stackTrace);
    }
  }

  /// Сохранить настройки
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await Future.wait([
        prefs.setBool('notif_message', state.messageNotifications),
        prefs.setBool('notif_sound', state.soundEnabled),
        prefs.setBool('notif_vibration', state.vibrationEnabled),
        prefs.setBool('notif_preview', state.showPreview),
        prefs.setBool('notif_in_app', state.inAppNotifications),
        prefs.setBool('notif_call', state.callNotifications),
        prefs.setBool('notif_group', state.groupNotifications),
        prefs.setBool('notif_contact', state.contactRequestNotifications),
        prefs.setBool('notif_system', state.systemNotifications),
        prefs.setBool('notif_dnd', state.doNotDisturb),
        prefs.setString('notif_sound_type', state.notificationSound),
        prefs.setInt('notif_dnd_start', state.doNotDisturbStart),
        prefs.setInt('notif_dnd_end', state.doNotDisturbEnd),
      ]);

      AppLogger.i('Notification settings saved', 'NotifSettings');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save notification settings', 'NotifSettings', e, stackTrace);
    }
  }

  /// Установить уведомления сообщений
  Future<void> setMessageNotifications(bool enabled) async {
    state = state.copyWith(messageNotifications: enabled);
    await _saveSettings();
    AppLogger.d('Message notifications: $enabled', 'NotifSettings');
  }

  /// Установить звук
  Future<void> setSoundEnabled(bool enabled) async {
    state = state.copyWith(soundEnabled: enabled);
    await _saveSettings();
    AppLogger.d('Sound enabled: $enabled', 'NotifSettings');
  }

  /// Установить вибрацию
  Future<void> setVibrationEnabled(bool enabled) async {
    state = state.copyWith(vibrationEnabled: enabled);
    await _saveSettings();
    AppLogger.d('Vibration enabled: $enabled', 'NotifSettings');
  }

  /// Установить предпросмотр
  Future<void> setShowPreview(bool enabled) async {
    state = state.copyWith(showPreview: enabled);
    await _saveSettings();
    AppLogger.d('Show preview: $enabled', 'NotifSettings');
  }

  /// Установить уведомления в приложении
  Future<void> setInAppNotifications(bool enabled) async {
    state = state.copyWith(inAppNotifications: enabled);
    await _saveSettings();
    AppLogger.d('In-app notifications: $enabled', 'NotifSettings');
  }

  /// Установить уведомления звонков
  Future<void> setCallNotifications(bool enabled) async {
    state = state.copyWith(callNotifications: enabled);
    await _saveSettings();
    AppLogger.d('Call notifications: $enabled', 'NotifSettings');
  }

  /// Установить уведомления групп
  Future<void> setGroupNotifications(bool enabled) async {
    state = state.copyWith(groupNotifications: enabled);
    await _saveSettings();
    AppLogger.d('Group notifications: $enabled', 'NotifSettings');
  }

  /// Установить уведомления контактов
  Future<void> setContactRequestNotifications(bool enabled) async {
    state = state.copyWith(contactRequestNotifications: enabled);
    await _saveSettings();
    AppLogger.d('Contact request notifications: $enabled', 'NotifSettings');
  }

  /// Установить системные уведомления
  Future<void> setSystemNotifications(bool enabled) async {
    state = state.copyWith(systemNotifications: enabled);
    await _saveSettings();
    AppLogger.d('System notifications: $enabled', 'NotifSettings');
  }

  /// Установить режим "Не беспокоить"
  Future<void> setDoNotDisturb(bool enabled) async {
    state = state.copyWith(doNotDisturb: enabled);
    await _saveSettings();
    AppLogger.d('Do not disturb: $enabled', 'NotifSettings');
  }

  /// Установить звук уведомлений
  Future<void> setNotificationSound(String sound) async {
    state = state.copyWith(notificationSound: sound);
    await _saveSettings();
    AppLogger.d('Notification sound: $sound', 'NotifSettings');
  }

  /// Установить время начала "Не беспокоить"
  Future<void> setDoNotDisturbStart(int hour) async {
    state = state.copyWith(doNotDisturbStart: hour);
    await _saveSettings();
    AppLogger.d('DND start: $hour:00', 'NotifSettings');
  }

  /// Установить время окончания "Не беспокоить"
  Future<void> setDoNotDisturbEnd(int hour) async {
    state = state.copyWith(doNotDisturbEnd: hour);
    await _saveSettings();
    AppLogger.d('DND end: $hour:00', 'NotifSettings');
  }

  /// Сбросить к настройкам по умолчанию
  Future<void> resetToDefaults() async {
    state = const NotificationSettings();
    await _saveSettings();
    AppLogger.i('Notification settings reset to defaults', 'NotifSettings');
  }
}

/// Провайдер настроек уведомлений
final notificationSettingsProvider = 
    StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>((ref) {
  return NotificationSettingsNotifier();
});
