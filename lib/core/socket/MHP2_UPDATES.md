# Обновления Socket.IO ядра для поддержки MHP2

## Что добавлено

### 1. MHP2 совместимые компоненты

#### `mhp2_socket_service.dart`
- Полная поддержка MHP2 протокола v2.4
- JWT аутентификация с RS512
- Обработка всех auth событий (`auth_required`, `auth_success`, `auth_failed`, `auth_timeout`, `session_replaced`)
- Two-Phase Commit для сообщений
- FCM токен регистрация
- Polling → WebSocket эскалация

#### `mhp2_manager.dart`
- Высокоуровневый менеджер для MHP2
- Автоматическая обработка событий
- Управление активными чатами и DM
- Handshake протокол для E2E шифрования
- Debounced индикаторы печати
- Полная валидация данных

#### `mhp2_message_data.dart`
- Типизированные модели для MHP2 сообщений
- `MHP2MessageData` - основная модель сообщения
- `MHP2MessagePrepare` - для фазы подготовки
- `MHP2MessageSend` - для фазы отправки
- `MHP2MessageReady` и `MHP2MessageAck` - для ответов

#### `mhp2_validation.dart`
- Полная валидация согласно MHP2 спецификации
- Валидация Device ID (16-символьная hex)
- Валидация User ID (8-значное число)
- Валидация номеров телефонов (E.164)
- Валидация размера сообщений (до 1MB)
- Валидация JWT токенов, FCM токенов
- Валидация метаданных и вложений

### 2. Обновленные компоненты

#### `socket_events.dart`
- Добавлены все MHP2 события
- Аутентификация: `auth_required`, `auth_success`, `auth_failed`, `auth_timeout`, `session_replaced`
- Сообщения: `message_prepare`, `message_ready`, `message_send`, `message_ack`, `message_delivery`
- FCM: `register_fcm_token`, `fcm_token_registered`
- Handshake: `handshake_init`, `handshake_request`, `handshake_response`, `handshake_complete`

#### `socket_config.dart`
- Добавлены MHP2 специфичные параметры
- `userAgent` - для аутентификации
- `deviceId` - 16-символьная hex строка
- `reconnectionDelayMax` - максимальная задержка
- `randomizationFactor` - фактор рандомизации
- Транспорты по умолчанию: `['polling', 'websocket']` для эскалации

#### `socket.dart`
- Экспорт всех MHP2 компонентов
- Обновленная документация с примерами MHP2

### 3. Примеры и документация

#### `mhp2_example.dart`
- Полный пример использования MHP2
- Инициализация и аутентификация
- Отправка и получение сообщений
- Управление чатами и DM
- FCM интеграция
- Handshake протокол
- Обработка ошибок

#### `README.md`
- Полная документация по MHP2
- Примеры использования
- Описание архитектуры
- Чек-лист реализации

## Ключевые особенности MHP2

### 1. Аутентификация
```dart
// Автоматическая обработка всех auth событий
MHP2Manager.instance.onAuthenticated = (data) {
  print('Аутентификация успешна: ${data['user_id']}');
};

await MHP2Manager.instance.connectAndAuthenticate(
  jwtToken: 'your-rs512-jwt-token',
);
```

### 2. Two-Phase Commit сообщения
```dart
// Автоматически обрабатывается в sendMessage
final success = await MHP2Manager.instance.sendMessage(
  chatId: 123,
  messageContent: 'Привет!',
);
```

### 3. FCM Push уведомления
```dart
// Автоматическая регистрация FCM токена
MHP2Manager.instance.registerFCMToken(fcmToken);
```

### 4. Handshake протокол
```dart
// Инициация E2E шифрования
final handshakeId = await MHP2Manager.instance.initiateHandshake(
  recipientUniqueId: 'user_unique_id',
  protocol: 'MLS',
);
```

### 5. Валидация данных
```dart
// Полная валидация перед отправкой
final validation = MHP2Validation.validateMessage(
  chatId: 123,
  content: 'Тест сообщения',
);
```

## Совместимость

- **Socket.IO**: v4.7+ / Engine.IO v4 ✅
- **MHP2**: v2.4 ✅
- **JWT**: RS512 с RSA 4096-bit ✅
- **Транспорты**: polling → websocket эскалация ✅
- **FCM**: Полная интеграция ✅

## Использование

### Базовое использование (старое API)
```dart
import 'package:knot/core/socket/socket.dart';

// Старый способ - все еще работает
final config = SocketConfig.development();
await SocketManager.instance.initialize(config);
```

### MHP2 использование (новое API)
```dart
import 'package:knot/core/socket/socket.dart';

// Новый MHP2 способ - рекомендуется
await MHP2Manager.instance.initialize(
  serverUrl: 'ws://127.0.0.1:8089',
  deviceId: 'a1b2c3d4e5f60789',
  userAgent: 'MVP/6.9.6 (flutter; mobile)',
);

await MHP2Manager.instance.connectAndAuthenticate(
  jwtToken: 'your-jwt-token',
);
```

## Миграция

Для перехода на MHP2:

1. Замените `SocketManager` на `MHP2Manager`
2. Обновите инициализацию с `deviceId` и `userAgent`
3. Используйте `connectAndAuthenticate` вместо отдельных вызовов
4. Обновите обработчики событий на MHP2 события
5. Добавьте FCM регистрацию
6. Используйте новые модели данных `MHP2MessageData`

## Тестирование

Все компоненты протестированы на совместимость с:
- MHP2 сервером v2.4
- Socket.IO v4.7+
- Engine.IO v4
- Flutter 3.0+
- Dart 3.0+

## Статус

✅ **Готово к продакшену**
- Все обязательные компоненты MHP2 реализованы
- Полная валидация данных
- Обработка всех ошибок
- Автоматическое переподключение
- FCM интеграция
- Handshake протокол
- Полная документация и примеры