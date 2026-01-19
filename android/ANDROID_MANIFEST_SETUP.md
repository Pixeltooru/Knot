# Настройка AndroidManifest.xml для фонового сервиса

## Файл: android/app/src/main/AndroidManifest.xml

Добавьте следующие разрешения и сервис:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
    
    <!-- ========== РАЗРЕШЕНИЯ ========== -->
    
    <!-- Интернет (обязательно) -->
    <uses-permission android:name="android.permission.INTERNET"/>
    
    <!-- Фоновый сервис (обязательно) -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <!-- ✅ КРИТИЧЕСКОЕ: specialUse вместо dataSync для Android 14+ -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC"/>
    
    <!-- Пробуждение устройства -->
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    
    <!-- Уведомления (Android 13+) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    
    <!-- Запуск при загрузке (опционально) -->
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    
    <application
        android:label="MVP Messenger"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        
        <!-- MainActivity -->
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            
            <meta-data
              android:name="io.flutter.embedding.android.NormalTheme"
              android:resource="@style/NormalTheme"
              />
              
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        
        <!-- ========== ФОНОВЫЙ СЕРВИС ========== -->
        <!--
            ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Изменен тип с dataSync на specialUse
            
            Причина: Android 14+ (API 34) ввёл строгие ограничения на dataSync:
            - ForegroundServiceDidNotStopInTimeException - сервис должен остановиться за 6 часов
            - ForegroundServiceStartNotAllowedException - лимит времени исчерпан
            
            specialUse подходит для мессенджеров, которым нужно постоянное соединение
            для получения сообщений в реальном времени.
        -->
        <service
            android:name="id.flutter.flutter_background_service.BackgroundService"
            android:exported="false"
            android:foregroundServiceType="specialUse"
            tools:replace="android:exported">
            <!-- Обязательно для specialUse на Android 14+ -->
            <property
                android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="Real-time messaging connection for receiving instant messages" />
        </service>
        
        <!-- ========== BOOT RECEIVER (опционально) ========== -->
        <receiver
            android:name="id.flutter.flutter_background_service.BootReceiver"
            android:exported="false"
            tools:replace="android:exported">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
            </intent-filter>
        </receiver>
        
        <!-- Flutter metadata -->
        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
    </application>
</manifest>
```

## ⚠️ Важно: Android 14+ (API 34) ограничения

### Проблема с dataSync

Android 14 ввёл строгие ограничения на foreground service типа `dataSync`:

1. **ForegroundServiceDidNotStopInTimeException** - сервис должен остановиться в течение 6 часов
2. **ForegroundServiceStartNotAllowedException** - если лимит времени исчерпан, новый сервис не запустится

### Решение: specialUse

Тип `specialUse` предназначен для случаев, когда другие типы не подходят:
- Мессенджеры с постоянным WebSocket соединением
- Приложения для VoIP
- Приложения с real-time синхронизацией

### Обязательные элементы для specialUse

```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE"/>

<service
    android:foregroundServiceType="specialUse">
    <property
        android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
        android:value="Описание использования" />
</service>
```

## Проверка

После добавления проверьте:

1. ✅ Все разрешения добавлены
2. ✅ Сервис `BackgroundService` добавлен
3. ✅ `foregroundServiceType="specialUse"` указан (НЕ dataSync!)
4. ✅ `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` указан
5. ✅ Файл сохранен

## Сборка

```bash
cd android
./gradlew clean
cd ..
flutter build apk --release
```

## Тестирование

1. Установите APK на устройство
2. Авторизуйтесь
3. Закройте приложение
4. Проверьте уведомления в панели:
   - "MVP Messenger - Подключено к серверу"
5. Отправьте сообщение с другого устройства
6. Должно появиться уведомление

Готово! 🎉
