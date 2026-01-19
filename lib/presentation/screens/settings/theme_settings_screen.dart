// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/theme_provider.dart';
import '../../providers/message_style_provider.dart';
import '../../../core/theme/flyer_theme.dart';

/// 🎨 Полностью переработанный экран настроек темы и стиля
class ThemeSettingsScreen extends ConsumerWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);
    final messageStyleState = ref.watch(messageStyleProvider);
    final messageStyleNotifier = ref.read(messageStyleProvider.notifier);
    
    // Преобразуем ThemeMode в строку
    String themeMode;
    switch (themeState.themeMode) {
      case ThemeMode.light:
        themeMode = 'light';
        break;
      case ThemeMode.dark:
        themeMode = 'dark';
        break;
      default:
        themeMode = 'system';
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎨 Внешний вид'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // ========== РАЗДЕЛ: ТЕМА ==========
          _buildSectionHeader('🌓 Тема оформления', context),
          _buildThemeCard(
            context,
            'Системная',
            'Следовать настройкам системы',
            Icons.settings_suggest,
            'system',
            themeMode,
            () => themeNotifier.setThemeMode(ThemeMode.system),
          ),
          _buildThemeCard(
            context,
            'Светлая',
            'Яркий и чистый интерфейс',
            Icons.light_mode,
            'light',
            themeMode,
            () => themeNotifier.setThemeMode(ThemeMode.light),
          ),
          _buildThemeCard(
            context,
            'Тёмная',
            'Комфортно для глаз в темноте',
            Icons.dark_mode,
            'dark',
            themeMode,
            () => themeNotifier.setThemeMode(ThemeMode.dark),
          ),
          
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          
          // ========== РАЗДЕЛ: ЦВЕТОВАЯ СХЕМА ==========
          _buildSectionHeader('🎨 Цветовая схема', context),
          _buildColorSchemeCard(
            context,
            'По умолчанию',
            'Стандартные цвета',
            Icons.palette,
            'default',
            themeState.colorScheme,
            () async {
              await themeNotifier.setColorScheme('default');
            },
          ),
          _buildColorSchemeCard(
            context,
            'Just Purple Like',
            'Фиолетовый градиент везде',
            Icons.gradient,
            'purpleGradient',
            themeState.colorScheme,
            () async {
              await themeNotifier.setColorScheme('purpleGradient');
            },
          ),
          
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          
          // ========== РАЗДЕЛ: АКЦЕНТНЫЙ ЦВЕТ ==========
          _buildSectionHeader('🎨 Акцентный цвет', context),
          _buildColorGrid(ref, themeState, themeNotifier),
          
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          
          // ========== РАЗДЕЛ: СТИЛЬ СООБЩЕНИЙ ==========
          _buildSectionHeader('💬 Стиль сообщений', context),
          _buildMessageStyleCard(
            context,
            MessageStyle.whatsapp,
            messageStyleState.style,
            Icons.chat_bubble,
            () => messageStyleNotifier.setMessageStyle(MessageStyle.whatsapp),
          ),
          _buildMessageStyleCard(
            context,
            MessageStyle.minimal,
            messageStyleState.style,
            Icons.chat,
            () => messageStyleNotifier.setMessageStyle(MessageStyle.minimal),
          ),
          _buildMessageStyleCard(
            context,
            MessageStyle.rounded,
            messageStyleState.style,
            Icons.bubble_chart,
            () => messageStyleNotifier.setMessageStyle(MessageStyle.rounded),
          ),
          
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          
          // ========== РАЗДЕЛ: ДОПОЛНИТЕЛЬНО ==========
          _buildSectionHeader('⚙️ Дополнительно', context),
          SwitchListTile(
            title: const Text('AMOLED тёмная тема'),
            subtitle: const Text('Истинно чёрный фон для OLED экранов'),
            value: themeState.amoledTheme,
            onChanged: (value) {
              themeNotifier.setAmoledTheme(value);
            },
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          SwitchListTile(
            title: const Text('Компактный вид'),
            subtitle: const Text('Уменьшить размер элементов интерфейса'),
            value: themeState.compactView,
            onChanged: (value) {
              themeNotifier.setCompactView(value);
            },
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          SwitchListTile(
            title: const Text('Анимации'),
            subtitle: const Text('Включить плавные переходы и анимации'),
            value: themeState.animationsEnabled,
            onChanged: (value) {
              themeNotifier.setAnimationsEnabled(value);
            },
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// Построить заголовок раздела
  Widget _buildSectionHeader(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  /// Построить карточку выбора темы
  Widget _buildThemeCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    String value,
    String currentValue,
    VoidCallback onTap,
  ) {
    final isSelected = value == currentValue;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        elevation: isSelected ? 4 : 0,
        color: isSelected
            ? FlyerTheme.primaryBlue.withValues(alpha: 0.1)
            : (isDark ? FlyerTheme.neutral800 : Colors.white),
        child: ListTile(
          leading: Icon(
            icon,
            color: isSelected ? FlyerTheme.primaryBlue : Colors.grey,
            size: 28,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? FlyerTheme.primaryBlue : null,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: isSelected
              ? Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FlyerTheme.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }

  /// Построить сетку выбора цветов
  Widget _buildColorGrid(WidgetRef ref, ThemeState themeState, dynamic themeNotifier) {
    final colors = [
      ('Синий', 'blue', Colors.blue),
      ('Зелёный', 'green', Colors.green),
      ('Фиолетовый', 'purple', Colors.purple),
      ('Оранжевый', 'orange', Colors.orange),
      ('Красный', 'red', Colors.red),
      ('Розовый', 'pink', Colors.pink),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: colors.map((color) {
          final isSelected = color.$2 == themeState.accentColor;
          return GestureDetector(
            onTap: () => themeNotifier.setAccentColor(color.$2),
            child: Card(
              elevation: isSelected ? 4 : 0,
              color: color.$3.withValues(alpha: 0.1),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.$3,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: color.$3.withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        color.$1,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  if (isSelected)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: color.$3,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Построить карточку стиля сообщений
  Widget _buildMessageStyleCard(
    BuildContext context,
    MessageStyle style,
    MessageStyle currentStyle,
    IconData icon,
    VoidCallback onTap,
  ) {
    final isSelected = style == currentStyle;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        elevation: isSelected ? 4 : 0,
        color: isSelected
            ? FlyerTheme.primaryBlue.withValues(alpha: 0.1)
            : null,
        child: ListTile(
          leading: Icon(
            icon,
            color: isSelected ? FlyerTheme.primaryBlue : Colors.grey,
            size: 28,
          ),
          title: Text(
            style.displayName,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: isSelected ? FlyerTheme.primaryBlue : null,
            ),
          ),
          subtitle: Text(style.description),
          trailing: isSelected
              ? Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FlyerTheme.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                )
              : Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey,
                ),
          onTap: onTap,
        ),
      ),
    );
  }

  /// Построить карточку выбора цветовой схемы
  Widget _buildColorSchemeCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    String value,
    String currentValue,
    Function() onTap,
  ) {
    final isSelected = value == currentValue;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        elevation: isSelected ? 4 : 0,
        color: isSelected
            ? FlyerTheme.primaryBlue.withValues(alpha: 0.1)
            : (isDark ? FlyerTheme.neutral800 : Colors.white),
        child: ListTile(
          leading: Icon(
            icon,
            color: isSelected ? FlyerTheme.primaryBlue : Colors.grey,
            size: 28,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? FlyerTheme.primaryBlue : null,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: isSelected
              ? Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FlyerTheme.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
