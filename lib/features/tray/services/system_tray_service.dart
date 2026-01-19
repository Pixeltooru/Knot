import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import '../../../core/utils/logger.dart';

/// Сервис для работы с system tray (Windows/macOS/Linux)
class SystemTrayService with TrayListener, WindowListener {
  static final SystemTrayService _instance = SystemTrayService._internal();
  
  factory SystemTrayService() => _instance;
  
  SystemTrayService._internal();
  
  bool _isInitialized = false;
  
  /// Callback для показа диалога "О программе"
  VoidCallback? _onShowAbout;
  
  /// Проверка поддержки платформы
  bool get isSupported => !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  
  /// Установить callback для диалога "О программе"
  void setAboutCallback(VoidCallback callback) {
    _onShowAbout = callback;
  }
  
  /// Инициализация system tray
  Future<void> initialize() async {
    if (!isSupported) {
      AppLogger.w('System tray not supported on ${kIsWeb ? 'web' : Platform.operatingSystem}', 'Tray');
      return;
    }
    
    if (_isInitialized) {
      AppLogger.d('System tray already initialized', 'Tray');
      return;
    }
    
    try {
      // Инициализация window manager
      await windowManager.ensureInitialized();
      
      // Настройка окна
      const windowOptions = WindowOptions(
        size: Size(1200, 800),
        minimumSize: Size(800, 600),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.normal,
        title: 'MVP Messenger',
      );
      
      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      });
      
      // Инициализация tray иконки
      String iconPath;
      if (Platform.isWindows) {
        iconPath = 'assets/active.ico';
      } else if (Platform.isMacOS) {
        iconPath = 'assets/mvp_icon.png';
      } else {
        iconPath = 'assets/mvp_icon.png';
      }
      
      await trayManager.setIcon(iconPath);
      await trayManager.setToolTip('MVP Messenger - Отключено');
      
      // Создание меню
      await _buildMenu();
      
      // Регистрируем listeners
      trayManager.addListener(this);
      windowManager.addListener(this);
      
      // Настраиваем предотвращение закрытия
      await windowManager.setPreventClose(true);
      
      _isInitialized = true;
      AppLogger.i('System tray initialized for ${kIsWeb ? 'web' : Platform.operatingSystem}', 'Tray');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize system tray', 'Tray', e, stackTrace);
    }
  }
  
  /// Обновление статуса подключения в tooltip
  Future<void> updateConnectionStatus(bool isConnected) async {
    if (!_isInitialized) return;
    
    try {
      final status = isConnected ? 'Подключено' : 'Отключено';
      await trayManager.setToolTip('MVP Messenger - $status');
      AppLogger.d('Tray tooltip updated: $status', 'Tray');
    } catch (e) {
      AppLogger.e('Failed to update tray tooltip', 'Tray', e);
    }
  }
  
  /// Построение меню tray
  Future<void> _buildMenu() async {
    final menu = Menu(
      items: [
        MenuItem(
          key: 'show',
          label: 'Открыть MVP Messenger',
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'settings',
          label: 'Настройки',
        ),
        MenuItem(
          key: 'about',
          label: 'О программе',
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'exit',
          label: 'Выход',
        ),
      ],
    );
    
    await trayManager.setContextMenu(menu);
  }
  
  /// Обработка кликов по меню
  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        _showWindow();
        break;
      case 'settings':
        _showWindow();
        break;
      case 'about':
        _showAbout();
        break;
      case 'exit':
        _exitApp();
        break;
    }
  }
  
  /// Обработка левого клика по иконке
  @override
  void onTrayIconMouseDown() {
    _toggleWindow();
  }
  
  /// Обработка правого клика по иконке
  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }
  
  /// Показать окно
  Future<void> _showWindow() async {
    try {
      await windowManager.show();
      await windowManager.focus();
      await windowManager.restore();
      AppLogger.d('Window shown', 'Tray');
    } catch (e) {
      AppLogger.e('Failed to show window', 'Tray', e);
    }
  }
  
  /// Скрыть окно
  Future<void> _hideWindow() async {
    try {
      await windowManager.hide();
      AppLogger.d('Window hidden', 'Tray');
    } catch (e) {
      AppLogger.e('Failed to hide window', 'Tray', e);
    }
  }
  
  /// Переключить видимость окна
  Future<void> _toggleWindow() async {
    try {
      final isVisible = await windowManager.isVisible();
      if (isVisible) {
        await _hideWindow();
      } else {
        await _showWindow();
      }
    } catch (e) {
      AppLogger.e('Failed to toggle window', 'Tray', e);
    }
  }
  
  /// Показать окно "О программе"
  void _showAbout() {
    AppLogger.d('Show about dialog', 'Tray');
    
    // Сначала показываем окно
    _showWindow();
    
    // Затем вызываем callback для показа диалога
    if (_onShowAbout != null) {
      // Небольшая задержка чтобы окно успело появиться
      Future.delayed(const Duration(milliseconds: 300), () {
        _onShowAbout?.call();
      });
    }
  }
  
  /// Выход из приложения
  Future<void> _exitApp() async {
    try {
      AppLogger.i('Exiting application from tray', 'Tray');
      await windowManager.destroy();
      exit(0);
    } catch (e) {
      AppLogger.e('Failed to exit app', 'Tray', e);
    }
  }
  
  /// Обновить tooltip
  Future<void> updateTooltip(String tooltip) async {
    if (!_isInitialized) return;
    
    try {
      await trayManager.setToolTip(tooltip);
    } catch (e) {
      AppLogger.e('Failed to update tooltip', 'Tray', e);
    }
  }
  
  /// Обновить иконку
  Future<void> updateIcon(String iconPath) async {
    if (!_isInitialized) return;
    
    try {
      await trayManager.setIcon(iconPath);
    } catch (e) {
      AppLogger.e('Failed to update icon', 'Tray', e);
    }
  }
  
  /// Показать уведомление через tray
  Future<void> showNotification({
    required String title,
    required String message,
  }) async {
    if (!_isInitialized) return;
    
    try {
      // System tray не поддерживает уведомления напрямую
      // Используем NativeNotificationService
      AppLogger.d('Notification: $title - $message', 'Tray');
    } catch (e) {
      AppLogger.e('Failed to show notification', 'Tray', e);
    }
  }
  
  /// Очистка ресурсов
  Future<void> dispose() async {
    try {
      trayManager.removeListener(this);
      windowManager.removeListener(this);
      await trayManager.destroy();
      _isInitialized = false;
      AppLogger.d('System tray disposed', 'Tray');
    } catch (e) {
      AppLogger.e('Failed to dispose system tray', 'Tray', e);
    }
  }
  
  /// WindowListener - обработка закрытия окна
  @override
  void onWindowClose() {
    // Вместо закрытия - минимизируем в tray
    windowManager.hide();
    AppLogger.d('Window minimized to tray', 'Tray');
  }
  
  @override
  void onWindowMinimize() {
    AppLogger.d('Window minimized', 'Tray');
  }
  
  @override
  void onWindowRestore() {
    AppLogger.d('Window restored', 'Tray');
  }
  
  @override
  void onWindowFocus() {
    AppLogger.d('Window focused', 'Tray');
  }
  
  @override
  void onWindowBlur() {
    AppLogger.d('Window blurred', 'Tray');
  }
}
