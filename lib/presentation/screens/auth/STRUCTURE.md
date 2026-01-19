# 📐 Структура модуля авторизации

## Архитектура

Модуль авторизации разделен на **три слоя** для максимальной переиспользуемости и чистоты кода:

```
auth/
├── login_screen_new.dart          # 🎨 UI слой (экран входа)
├── register_screen_new.dart       # 🎨 UI слой (экран регистрации)
├── services/                      # 🔧 Бизнес-логика
│   ├── auth_form_service.dart     # Валидация и форматирование
│   ├── auth_ui_service.dart       # Управление UI (диалоги, snackbars)
│   └── auth_logic_service.dart    # Бизнес-логика авторизации
└── widgets/                       # 🎯 Переиспользуемые компоненты
    ├── auth_header.dart           # Заголовок с логотипом
    ├── auth_text_field.dart       # Текстовые поля (включает AuthPasswordField)
    └── auth_buttons.dart          # Кнопки
```

## 📊 Слои архитектуры

### 1️⃣ UI Слой (Экраны)
**Файлы:** `login_screen_new.dart`, `register_screen_new.dart`

**Ответственность:**
- Управление состоянием экрана (`_isLoading`, контроллеры)
- Обработка lifecycle событий (`initState`, `dispose`)
- Вызов методов сервисов
- Отрисовка UI с использованием компонентов

**Пример:**
```dart
Future<void> _login() async {
  if (!_formKey.currentState!.validate()) return;
  setState(() => _isLoading = true);
  
  try {
    await AuthLogicService.login(
      context: context,
      ref: ref,
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
    );
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}
```

### 2️⃣ Сервисы (Бизнес-логика)

#### AuthFormService
**Ответственность:** Валидация и форматирование данных форм

```dart
// Валидация
String? error = AuthFormService.validateIdentifier(value);
String? error = AuthFormService.validatePassword(value);
String? error = AuthFormService.validatePhone(value);

// Форматирование
String formatted = AuthFormService.formatPhone('+79123456789');
String formatted = AuthFormService.formatNickname('user@name');
```

#### AuthUIService
**Ответственность:** Управление UI элементами (диалоги, уведомления)

```dart
// Диалоги
bool result = await AuthUIService.showSessionExpiredDialog(context);
await AuthUIService.showErrorDialog(context, title: '...', message: '...');

// Уведомления
AuthUIService.showSuccessSnackBar(context, message: '✅ Успешно!');
AuthUIService.showErrorSnackBar(context, message: '❌ Ошибка!');
```

#### AuthLogicService
**Ответственность:** Бизнес-логика авторизации

```dart
// Вход
bool success = await AuthLogicService.login(
  context: context,
  ref: ref,
  identifier: '...',
  password: '...',
);

// Регистрация
bool success = await AuthLogicService.register(
  context: context,
  ref: ref,
  phone: '...',
  password: '...',
  name: '...',
  nickname: '...',
);

// Управление сессией
await AuthLogicService.checkSessionState(
  context: context,
  ref: ref,
  onSessionExpired: () {},
);
```

### 3️⃣ Компоненты UI (Widgets)

#### AuthHeader
Заголовок с логотипом и анимацией

```dart
AuthHeader(
  title: 'Добро пожаловать!',
  subtitle: 'Войдите в свой аккаунт',
  animated: true,
)
```

#### AuthTextField & AuthPasswordField
Текстовые поля с встроенной валидацией

```dart
AuthTextField(
  controller: _phoneController,
  label: 'Телефон',
  icon: Icons.phone,
  keyboardType: TextInputType.phone,
  validator: AuthFormService.validatePhone,
)

AuthPasswordField(
  controller: _passwordController,
  label: 'Пароль',
  validator: AuthFormService.validatePassword,
  onFieldSubmitted: _login,
)
```

#### AuthButton & AuthLinkButton
Кнопки с поддержкой loading состояния

```dart
AuthButton(
  label: 'Войти',
  isLoading: _isLoading,
  onPressed: _login,
)

AuthLinkButton(
  text: 'Нет аккаунта? ',
  linkText: 'Создать',
  onPressed: () => context.go('/register'),
)
```

## 🔄 Поток данных

```
UI Слой (Экран)
    ↓
AuthLogicService (бизнес-логика)
    ↓
AuthFormService (валидация)
    ↓
AuthProvider (состояние)
    ↓
API Service (сервер)
    ↓
AuthUIService (уведомления)
    ↓
UI Слой (обновление)
```

## 📋 Чек-лист использования

При добавлении нового функционала в авторизацию:

- [ ] Добавить валидацию в `AuthFormService`
- [ ] Добавить UI логику в `AuthLogicService`
- [ ] Создать компонент в `widgets/` если нужен новый элемент
- [ ] Использовать компоненты вместо прямого создания UI
- [ ] Проверить `mounted` перед обращением к контексту
- [ ] Добавить обработку ошибок через `AuthUIService`

## 🚀 Преимущества такой структуры

✅ **Переиспользуемость** - компоненты и сервисы используются в разных экранах  
✅ **Тестируемость** - сервисы легко тестировать отдельно  
✅ **Чистота кода** - экраны содержат только UI логику  
✅ **Масштабируемость** - легко добавлять новые функции  
✅ **Консистентность** - единообразный дизайн и поведение  

## 📝 Размеры файлов после рефакторинга

| Файл | До | После | Сокращение |
|------|-----|-------|-----------|
| login_screen_new.dart | 11.7 KB | 4.9 KB | **58%** ↓ |
| register_screen_new.dart | 7.5 KB | 4.5 KB | **40%** ↓ |
| **Итого** | **19.2 KB** | **9.4 KB** | **51%** ↓ |

Логика перенесена в сервисы и компоненты, что делает экраны более читаемыми и поддерживаемыми.
