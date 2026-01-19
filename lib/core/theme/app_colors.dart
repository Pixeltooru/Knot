import 'package:flutter/material.dart';

/// Цветовая палитра приложения
class AppColors {
  // Primary colors - Default Theme (Синий)
  static const Color primary = Color(0xFF0066FF); // Синий
  static const Color primaryDark = Color(0xFF0052CC); // Тёмный синий
  static const Color primaryLight = Color(0xFF3385FF); // Светлый синий
  
  // Secondary colors - Default Theme (Фиолетовый)
  static const Color secondary = Color(0xFF7C3AED); // Фиолетовый
  static const Color secondaryDark = Color(0xFF6D28D9); // Тёмный фиолетовый
  static const Color secondaryLight = Color(0xFFA78BFA); // Светлый фиолетовый
  
  // Accent colors
  static const Color accent = Color(0xFF06B6D4); // Cyan
  static const Color accentDark = Color(0xFF0891B2);
  static const Color accentLight = Color(0xFF22D3EE);
  
  // Status colors
  static const Color success = Color(0xFF10B981); // Зелёный
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error = Color(0xFFEF4444); // Red
  static const Color info = Color(0xFF3B82F6); // Blue
  
  // Online status
  static const Color online = Color(0xFF10B981); // Зелёный
  static const Color offline = Color(0xFF9CA3AF);
  static const Color away = Color(0xFFF59E0B);
  static const Color busy = Color(0xFFEF4444);
  
  // Message colors - Default Theme (Синий)
  static const Color myMessageBg = Color(0xFF0066FF);
  static const Color otherMessageBg = Color(0xFFF3F4F6);
  static const Color myMessageText = Colors.white;
  static const Color otherMessageText = Color(0xFF111827);
  
  // Light theme
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF9FAFB);
  static const Color lightSurfaceVariant = Color(0xFFF3F4F6);
  static const Color lightOnBackground = Color(0xFF111827);
  static const Color lightOnSurface = Color(0xFF374151);
  static const Color lightDivider = Color(0xFFE5E7EB);
  
  // Dark theme
  static const Color darkBackground = Color(0xFF111827);
  static const Color darkSurface = Color(0xFF1F2937);
  static const Color darkSurfaceVariant = Color(0xFF374151);
  static const Color darkOnBackground = Color(0xFFF9FAFB);
  static const Color darkOnSurface = Color(0xFFE5E7EB);
  static const Color darkDivider = Color(0xFF4B5563);
  
  // Gradients - Фиолетовый градиент
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF7B2CBF), Color(0xFF9D4EDD), Color(0xFFC77DFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // Фиолетовый градиент для сообщений
  static const LinearGradient messageGradient = LinearGradient(
    colors: [Color(0xFF7B2CBF), Color(0xFF9D4EDD)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF9D4EDD), Color(0xFFC77DFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFFF9FAFB), Color(0xFFF3E5FF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  // Shadows
  static const List<BoxShadow> defaultShadow = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
  
  static const List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Color(0x26000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}
