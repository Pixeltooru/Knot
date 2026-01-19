# Socket.IO Ядро для KNOT с поддержкой MHP2

Полноценное Socket.IO ядро для мессенджера KNOT с поддержкой протокола MHP2 (Message Handling Protocol v2.4), Riverpod, автоматическим переподключением и типизированными событиями.

## Возможности

- ✅ **MHP2 протокол** - полная поддержка Message Handling Protocol v2.4
- ✅ **Two-Phase Commit** - надежная доставка сообщений
- ✅ **JWT аутентификация** - RS512 с обработкой всех auth событий
- ✅ **FCM интеграция** - push уведомления
- ✅ **Автоматическое переподключение** с экспоненциальной задержкой
- ✅ **Типизированные события** с константами MHP2
- ✅ **Riverpod интеграция** с провайдерами и контроллерами
- ✅ **Управление состоянием** с реактивными обновлениями
- ✅ **Комнаты чатов** с автоматическим присоединением/покиданием
- ✅ **Индикаторы печати** в реальном времени
- ✅ **Handshake протокол** для E2E шифрования
- ✅ **Валидация данных** согласно MHP2 спецификации
- ✅ **Расширения** для удобной работы
- ✅ **Логирование** с настраиваемыми уровнями

## Быстрый старт с MHP2

### 1. Инициализация в main.dart

```dart
import 'package:knot/core/socket/socket.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Инициализируем конфигурацию приложения
  await ConfigFallback.initialize();
  
  // Инициализируем MHP2 с автоматической конфигурацией
  await MHP2Manager.instance.initialize(
    serverUrl: MHP2ConfigHelper.getCurrentSocketIOUrl(), // https://httpapi.pixeltoo.ru/socket.io
    deviceId: await getStoredDeviceId(), // Получить из SharedPreferences
    userAgent: 'MVP/6.9.6 (flutter; mobile)',
  );
  
  runApp(ProviderScope(child: MyApp()));
}
```

Или используя готовые конфигурации:

```dart
// Для разработки
final config = MHP2ConfigHelper.createDevelopmentConfig();
await MHP2Manager.instance.initialize(
  serverUrl: config.serverUrl,
  deviceId: config.deviceId,
  userAgent: config.userAgent,
);

// Для продакшена
final config = MHP2ConfigHelper.createProductionConfig();
await MHP2Manager.instance.initialize(
  serverUrl: config.serverUrl,
  deviceId: config.deviceId,
  userAgent: config.userAgent,
);
```

### 2. Подключение и аутентификация MHP2

```dart
class LoginScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () async {
        try {
          await MHP2Manager.instance.connectAndAuthenticate(
            jwtToken: 'your-jwt-token', // RS512 JWT
          );
          // Переход на главный экран
        } catch (e) {
          // Обработка ошибки
        }
      },
      child: Text('Войти'),
    );
  }
}
```

### 3. Отправка сообщений (MHP2 Two-Phase Commit)

```dart
// Групповой чат
await MHP2Manager.instance.sendMessage(
  chatId: 123,
  messageContent: 'Привет всем!',
  messageType: 'text',
);

// Личное сообщение
await MHP2Manager.instance.sendMessage(
  recipientUniqueId: 'user_unique_id',
  messageContent: 'Привет!',
  messageType: 'text',
);
```

### 4. Обработка входящих сообщений

```dart
void setupMessageHandler() {
  MHP2Manager.instance.onMessageReceived = (messageData) {
    print('Получено: ${messageData.content}');
    print('От: ${messageData.from}');
    print('Тип: ${messageData.messageType}');
    
    // Расшифровать и сохранить сообщение
    final decryptedContent = decryptMessage(messageData.content);
    saveToDatabase(messageData.copyWith(content: decryptedContent));
  };
}
```

### 5. Управление чатами и DM

```dart
// Присоединение к групповому чату
await MHP2Manager.instance.joinChat(123);

// Присоединение к личным сообщениям
await MHP2Manager.instance.joinDM('user_unique_id');

// Покидание чата
await MHP2Manager.instance.leaveChat(123);
await MHP2Manager.instance.leaveDM('user_unique_id');
```

### 6. FCM Push уведомления

```dart
void setupFCM() async {
  final fcmToken = await FirebaseMessaging.instance.getToken();
  if (fcmToken != null) {
    MHP2Manager.instance.registerFCMToken(fcmToken);
  }
  
  // Обновление токена
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
    MHP2Manager.instance.registerFCMToken(newToken);
  });
}
```

## MHP2 Протокол

### Аутентификация

MHP2 использует JWT токены с RS512 алгоритмом:

```dart
// Обработка событий аутентификации
MHP2Manager.instance.onAuthenticated = (data) {
  print('Аутентификация успешна: ${data['user_id']}');
};

MHP2Manager.instance.onAuthError = (data) {
  print('Ошибка аутентификации: ${data['message']}');
};

MHP2Manager.instance.onSessionReplaced = (data) {
  print('Сессия заменена с другого устройства');
};
```

### Two-Phase Commit для сообщений

MHP2 использует двухфазный протокол для надежной доставки:

1. **Фаза 1: Подготовка** - `message_prepare` → `message_ready`
2. **Фаза 2: Отправка** - `message_send` → `message_ack`
3. **Фаза 3: Доставка** - `message_delivery`

```dart
// Автоматически обрабатывается в MHP2Manager.sendMessage()
final success = await MHP2Manager.instance.sendMessage(
  chatId: 123,
  messageContent: 'Тест сообщения',
);

if (success) {
  print('Сообщение отправлено успешно');
} else {
  print('Ошибка отправки сообщения');
}
```

### Handshake протокол

Для установки E2E шифрования:

```dart
// Инициация handshake
final handshakeId = await MHP2Manager.instance.initiateHandshake(
  recipientUniqueId: 'user_unique_id',
  protocol: 'MLS', // или 'Signal', 'OMEMO', 'OTR'
);

// Обработка входящих запросов
MHP2Manager.instance.onHandshakeRequest = (handshakeId, fromUserId) {
  // Показать пользователю запрос
  showHandshakeDialog(handshakeId, fromUserId);
};

// Ответ на handshake
void respondToHandshake(String handshakeId, bool accept) {
  MHP2Manager.instance.respondToHandshake(handshakeId, accept);
}
```

## Валидация данных

MHP2 включает полную валидацию согласно протоколу:

```dart
import 'package:knot/core/socket/mhp2_validation.dart';

// Валидация сообщения
final validation = MHP2Validation.validateMessage(
  chatId: 123,
  content: 'Тест сообщения',
  messageType: 'text',
);

if (!validation.isValid) {
  print('Ошибки валидации: ${validation.errorsAsString}');
}

// Валидация других данных
final isValidDeviceId = MHP2Validation.isValidDeviceId('a1b2c3d4e5f60789');
final isValidUserId = MHP2Validation.isValidUserId('12345678');
final isValidPhone = MHP2Validation.isValidPhoneNumber('+1234567890');
```

## Обработка ошибок

```dart
void setupErrorHandlers() {
  final manager = MHP2Manager.instance;
  
  manager.onTokenExpired = () {
    // Обновить JWT токен
    refreshJWTToken();
  };
  
  manager.onAccountBlocked = () {
    // Показать сообщение о блокировке
    showAccountBlockedDialog();
  };
  
  manager.onRateLimitExceeded = () {
    // Показать предупреждение о лимите
    showRateLimitWarning();
  };
  
  manager.onMessageError = (messageId, error, details) {
    // Обработать ошибку сообщения
    handleMessageError(messageId, error, details);
  };
}
```

## Статусы и индикаторы

```dart
// Обновление статуса пользователя
MHP2Manager.instance.updateUserStatus('online'); // 'offline', 'away', 'busy'

// Индикатор печати с debounce
void onTextChanged(String text, String chatId) {
  MHP2Manager.instance.onTextChanged(text, chatId);
}

// Или вручную
MHP2Manager.instance.sendTypingIndicator(chatId, true);
```

## Конфигурация

### Для разработки

```dart
// Автоматическая конфигурация
final config = MHP2ConfigHelper.createDevelopmentConfig();

// Или ручная
await MHP2Manager.instance.initialize(
  serverUrl: 'https://httpapi.pixeltoo.ru/socket.io',
  deviceId: await getStoredDeviceId(),
  userAgent: 'MVP/6.9.6 (flutter; mobile; development)',
);
```

### Для продакшена

```dart
// Автоматическая конфигурация
final config = MHP2ConfigHelper.createProductionConfig();

// Или ручная
await MHP2Manager.instance.initialize(
  serverUrl: 'https://httpapi.pixeltoo.ru/socket.io',
  deviceId: await getStoredDeviceId(),
  userAgent: 'MVP/6.9.6 (flutter; mobile; production)',
);
```

### Доступные серверы

```dart
// Получить список доступных серверов
final servers = MHP2ConfigHelper.getAvailableServers();
// ['https://httpapi.pixeltoo.ru', 'https://cfapi.pixeltoo.ru']

// Создать конфигурацию для конкретного сервера
final config = MHP2ConfigHelper.createServerConfig(
  'https://cfapi.pixeltoo.ru',
  enableLogging: true,
);
```

## Архитектура MHP2

### Основные компоненты

- **MHP2Manager** - главный менеджер для работы с MHP2 протоколом
- **MHP2SocketService** - низкоуровневый сервис Socket.IO с MHP2 поддержкой
- **MHP2MessageData** - модели данных для сообщений
- **MHP2Validation** - утилиты валидации данных
- **SocketConfig** - конфигурация подключения
- **SocketState** - состояние подключения

### События MHP2

```dart
// Аутентификация
SocketEvents.authRequired
SocketEvents.authSuccess
SocketEvents.authFailed
SocketEvents.authTimeout
SocketEvents.sessionReplaced

// Сообщения (Two-Phase Commit)
SocketEvents.messagePrepare
SocketEvents.messageReady
SocketEvents.messageSend
SocketEvents.messageAck
SocketEvents.messageDelivery

// FCM
SocketEvents.registerFcmToken
SocketEvents.fcmTokenRegistered

// Handshake
SocketEvents.handshakeInit
SocketEvents.handshakeRequest
SocketEvents.handshakeResponse
SocketEvents.handshakeComplete
```

## Примеры

Смотрите `mhp2_example.dart` для полных примеров использования всех возможностей MHP2 протокола.

## Совместимость

- **Socket.IO**: v4.7+ / Engine.IO v4
- **MHP2**: v2.4
- **Flutter**: 3.0+
- **Dart**: 3.0+

## Чек-лист реализации

### ✅ Обязательные компоненты MHP2:
- [x] Socket.IO клиент с поддержкой polling → websocket эскалации
- [x] JWT аутентификация с обработкой всех auth событий
- [x] MHP2 протокол с двухфазным commit
- [x] FCM интеграция для push уведомлений
- [x] Управление комнатами (join/leave chat/dm)
- [x] Валидация входных данных
- [x] Обработка ошибок и переподключение
- [x] Статусы и индикаторы печати
- [x] Handshake протокол

### ✅ Дополнительные возможности:
- [x] Riverpod интеграция
- [x] Типизированные модели данных
- [x] Расширения для удобной работы
- [x] Полная документация и примеры
- [x] Логирование для отладки