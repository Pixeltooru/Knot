/// Сервис для управления состоянием форм авторизации
class AuthFormService {
  // ============ ВАЛИДАЦИЯ =============
  
  /// Валидирует идентификатор (ID или телефон)
  static String? validateIdentifier(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите идентификатор';
    }
    if (value.length < 3) {
      return 'Идентификатор должен быть не менее 3 символов';
    }
    return null;
  }

  /// Валидирует пароль
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите пароль';
    }
    if (value.length < 6) {
      return 'Пароль должен быть не менее 6 символов';
    }
    return null;
  }

  /// Валидирует телефон
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите телефон';
    }
    if (!RegExp(r'^\+?[\d\s\-\(\)]{10,}$').hasMatch(value)) {
      return 'Введите корректный номер телефона';
    }
    return null;
  }

  /// Валидирует имя
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите имя';
    }
    if (value.length < 2) {
      return 'Имя должно быть не менее 2 символов';
    }
    return null;
  }

  /// Валидирует никнейм
  static String? validateNickname(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите никнейм';
    }
    if (value.length < 3) {
      return 'Никнейм должен быть не менее 3 символов';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return 'Никнейм может содержать только буквы, цифры и подчеркивание';
    }
    return null;
  }

  /// Валидирует совпадение паролей
  static String? validatePasswordMatch(String? password, String? confirm) {
    if (password != confirm) {
      return 'Пароли не совпадают';
    }
    return null;
  }

  // ============ ФОРМАТИРОВАНИЕ =============

  /// Форматирует телефон
  static String formatPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      return '+${digits.substring(0, 1)} ${digits.substring(1, 4)} ${digits.substring(4, 7)} ${digits.substring(7, 10)}';
    }
    return phone;
  }

  /// Форматирует никнейм (только буквы, цифры, подчеркивание)
  static String formatNickname(String nickname) {
    return nickname.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
  }

  // ============ ПРОВЕРКИ =============

  /// Проверяет, заполнены ли все поля
  static bool isFormValid({
    required String? identifier,
    required String? password,
    required String? phone,
    required String? name,
    required String? nickname,
    bool requirePhone = false,
    bool requireName = false,
    bool requireNickname = false,
  }) {
    if (identifier != null && identifier.isEmpty) return false;
    if (password != null && password.isEmpty) return false;
    if (requirePhone && (phone == null || phone.isEmpty)) return false;
    if (requireName && (name == null || name.isEmpty)) return false;
    if (requireNickname && (nickname == null || nickname.isEmpty)) return false;
    return true;
  }

  /// Проверяет, есть ли ошибки валидации
  static bool hasValidationErrors({
    required String? identifierError,
    required String? passwordError,
    String? phoneError,
    String? nameError,
    String? nicknameError,
  }) {
    return identifierError != null ||
        passwordError != null ||
        phoneError != null ||
        nameError != null ||
        nicknameError != null;
  }
}
