import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Диалог "О программе" для system tray
class AboutAppDialog {
  static Future<void> show(BuildContext context) async {
    debugPrint('🔍 About dialog requested');
    
    // Проверяем наличие Navigator
    final navigator = Navigator.maybeOf(context);
    if (navigator == null) {
      debugPrint('⚠️ No Navigator in context, trying to use root navigator');
      // Используем глобальный навигатор если локальный недоступен
      final rootContext = WidgetsBinding.instance.focusManager.rootScope.context;
      if (rootContext != null) {
        context = rootContext;
      } else {
        debugPrint('❌ Cannot show dialog: No valid Navigator context');
        return;
      }
    }
    
    // Проверяем наличие MaterialLocalizations
    try {
      final localizations = Localizations.of<MaterialLocalizations>(context, MaterialLocalizations);
      if (localizations == null) {
        debugPrint('⚠️ MaterialLocalizations not found, skipping about dialog');
        return;
      }
    } catch (e) {
      debugPrint('⚠️ Error checking MaterialLocalizations: $e');
      return;
    }
    
    final packageInfo = await PackageInfo.fromPlatform();
    
    if (!context.mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Image.asset(
              'assets/mvp_icon.png',
              width: 48,
              height: 48,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.messenger,
                size: 48,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            const Text('MVP Messenger'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Версия: ${packageInfo.version} (${packageInfo.buildNumber})',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text(
                'Современный мессенджер с end-to-end шифрованием',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              _buildFeatureItem(
                icon: Icons.lock,
                title: 'E2E Шифрование',
                description: 'RSA/AES + Server AES-256-GCM',
              ),
              const SizedBox(height: 12),
              _buildFeatureItem(
                icon: Icons.notifications,
                title: 'Уведомления',
                description: 'Работают даже при закрытом приложении',
              ),
              const SizedBox(height: 12),
              _buildFeatureItem(
                icon: Icons.video_call,
                title: 'WebRTC звонки',
                description: 'Аудио и видео звонки',
              ),
              const SizedBox(height: 12),
              _buildFeatureItem(
                icon: Icons.group,
                title: 'Групповые чаты',
                description: 'До 1000 участников',
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const Text(
                '© 2025 PixelToo',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'https://pixeltoo.ru',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
  
  static Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.blue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
