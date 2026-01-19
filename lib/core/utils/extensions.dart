import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Расширения для DateTime
extension DateTimeExtension on DateTime {
  /// Форматирование в строку для отображения
  String toDisplayString() {
    final now = DateTime.now();
    final diff = now.difference(this);
    
    if (diff.inDays == 0) {
      // Сегодня - показываем время
      return DateFormat('HH:mm').format(this);
    } else if (diff.inDays == 1) {
      // Вчера
      return 'Вчера';
    } else if (diff.inDays < 7) {
      // На этой неделе - показываем день недели
      return DateFormat('EEEE', 'ru').format(this);
    } else if (year == now.year) {
      // В этом году - показываем дату без года
      return DateFormat('d MMM', 'ru').format(this);
    } else {
      // Полная дата
      return DateFormat('d MMM yyyy', 'ru').format(this);
    }
  }
  
  /// Полное форматирование
  String toFullString() {
    return DateFormat('d MMMM yyyy, HH:mm', 'ru').format(this);
  }
  
  /// Только время
  String toTimeString() {
    return DateFormat('HH:mm').format(this);
  }
  
  /// Только дата
  String toDateString() {
    return DateFormat('d MMMM yyyy', 'ru').format(this);
  }
  
  /// Относительное время ("5 минут назад")
  String toRelativeString() {
    final now = DateTime.now();
    final diff = now.difference(this);
    
    if (diff.inSeconds < 60) {
      return 'только что';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} мин назад';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} ч назад';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} дн назад';
    } else {
      return toDisplayString();
    }
  }
}

/// Расширения для String
extension StringExtension on String {
  /// Проверка на валидность email
  bool get isValidEmail {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }
  
  /// Проверка на валидность телефона
  bool get isValidPhone {
    return RegExp(r'^\+?[1-9]\d{1,14}$').hasMatch(this);
  }
  
  /// Капитализация первой буквы
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
  
  /// Обрезка с многоточием
  String truncate(int maxLength) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength)}...';
  }
}

/// Расширения для BuildContext
extension BuildContextExtension on BuildContext {
  /// Theme
  ThemeData get theme => Theme.of(this);
  
  /// TextTheme
  TextTheme get textTheme => theme.textTheme;
  
  /// ColorScheme
  ColorScheme get colorScheme => theme.colorScheme;
  
  /// MediaQuery
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  
  /// Screen size
  Size get screenSize => mediaQuery.size;
  
  /// Screen width
  double get screenWidth => screenSize.width;
  
  /// Screen height
  double get screenHeight => screenSize.height;
  
  /// Padding
  EdgeInsets get padding => mediaQuery.padding;
  
  /// Is keyboard visible
  bool get isKeyboardVisible => mediaQuery.viewInsets.bottom > 0;
}

/// Расширения для List
extension ListExtension<T> on List<T> {
  /// Безопасный доступ к элементу
  T? elementAtOrNull(int index) {
    if (index < 0 || index >= length) return null;
    return this[index];
  }
}

/// Расширения для int (размер файла)
extension FileSizeExtension on int {
  /// Форматирование размера файла
  String toFileSize() {
    if (this < 1024) return '$this B';
    if (this < 1024 * 1024) return '${(this / 1024).toStringAsFixed(1)} KB';
    if (this < 1024 * 1024 * 1024) {
      return '${(this / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(this / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
