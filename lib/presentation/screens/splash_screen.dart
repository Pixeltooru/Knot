import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../../core/utils/logger.dart';
import '../../core/services/sound_service.dart'; // 🔊 Sound effects

/// ✅ ИСПРАВЛЕННЫЙ Splash Screen - ждет проверки сессии перед навигацией
/// Использует статический флаг для предотвращения повторной инициализации
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  
  /// ✅ КРИТИЧЕСКОЕ: Статический флаг для предотвращения повторной инициализации
  /// Используем DateTime для отслеживания времени последней инициализации
  static bool _isInitializing = false;
  static bool _hasNavigated = false;
  static DateTime? _lastInitTime;
  
  /// ✅ Сброс статических флагов (вызывается при logout)
  static void resetNavigationState() {
    _isInitializing = false;
    _hasNavigated = false;
    _lastInitTime = null;
    AppLogger.i('🔄 [SPLASH] Navigation state reset', 'Splash');
  }

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String _statusMessage = 'Запуск...';
  bool _isCheckingSession = true;
  bool _localInitStarted = false;

  @override
  void initState() {
    super.initState();
    // ✅ КРИТИЧЕСКОЕ: Проверяем не только статические флаги, но и время
    // Если прошло менее 5 секунд с последней инициализации - пропускаем
    final now = DateTime.now();
    final lastInit = SplashScreen._lastInitTime;
    final recentlyInitialized = lastInit != null &&
        now.difference(lastInit).inSeconds < 5;
    
    if (!SplashScreen._isInitializing && !SplashScreen._hasNavigated && !recentlyInitialized && !_localInitStarted) {
      _localInitStarted = true;
      _initializeAndCheckSession();
    } else {
      AppLogger.d('⏭️ [SPLASH] initState skipped: isInit=${SplashScreen._isInitializing}, hasNav=${SplashScreen._hasNavigated}, recent=$recentlyInitialized', 'Splash');
    }
  }
  
  @override
  void dispose() {
    super.dispose();
  }

  /// ✅ КРИТИЧЕСКОЕ: Инициализация и проверка сессии
  Future<void> _initializeAndCheckSession() async {
    // Предотвращаем повторный вызов
    if (SplashScreen._isInitializing || SplashScreen._hasNavigated) {
      AppLogger.d('⏭️ [SPLASH] Skipping - already initializing or navigated', 'Splash');
      return;
    }
    
    SplashScreen._isInitializing = true;
    SplashScreen._lastInitTime = DateTime.now();
    
    try {
      AppLogger.i('🚀 [SPLASH] Starting session check...', 'Splash');
      
      // Шаг 1: Ждем инициализации auth провайдера
      if (mounted) {
        setState(() => _statusMessage = 'Проверка авторизации...');
      }
      
      // ✅ КРИТИЧЕСКОЕ: НЕ передаем ref в init() - это вызывает ошибки после dispose
      // Вместо этого инициализируем без ref, а ref используем только локально
      final authNotifier = ref.read(authProvider.notifier);
      await authNotifier.init(context: context);
      
      // Небольшая задержка для завершения инициализации
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (!mounted) {
        SplashScreen._isInitializing = false;
        return;
      }
      
      // Шаг 2: Проверяем состояние авторизации
      final authState = ref.read(authProvider);
      
      AppLogger.i('🔍 [SPLASH] Auth state: isAuthenticated=${authState.isAuthenticated}, isLoading=${authState.isLoading}', 'Splash');
      
      // Если все еще загружается - ждем (максимум 3 секунды)
      if (authState.isLoading) {
        if (mounted) {
          setState(() => _statusMessage = 'Загрузка профиля...');
        }
        
        int waitCount = 0;
        while (mounted && ref.read(authProvider).isLoading && waitCount < 30) {
          await Future.delayed(const Duration(milliseconds: 100));
          waitCount++;
        }
      }
      
      if (!mounted) {
        SplashScreen._isInitializing = false;
        return;
      }
      
      // Шаг 3: Финальная проверка и навигация
      final finalAuthState = ref.read(authProvider);
      
      if (mounted) {
        setState(() => _isCheckingSession = false);
      }
      
      // Помечаем что навигация произошла ПЕРЕД навигацией
      SplashScreen._hasNavigated = true;
      SplashScreen._isInitializing = false;
      
      if (finalAuthState.isAuthenticated) {
        AppLogger.i('✅ [SPLASH] User authenticated, navigating to home', 'Splash');
        if (mounted) {
          setState(() => _statusMessage = 'Добро пожаловать!');
        }
        
        // 🔊 Воспроизводим звук успешной авторизации
        soundService.play(SoundType.authSuccess);
        
        await Future.delayed(const Duration(milliseconds: 200));
        if (mounted) {
          // ✅ КРИТИЧЕСКОЕ: Используем go() для замены маршрута
          context.go('/home');
        }
      } else {
        AppLogger.i('👤 [SPLASH] User not authenticated, navigating to login', 'Splash');
        if (mounted) {
          setState(() => _statusMessage = 'Требуется вход');
        }
        await Future.delayed(const Duration(milliseconds: 200));
        if (mounted) {
          context.go('/login');
        }
      }
      
    } catch (e) {
      AppLogger.e('❌ [SPLASH] Error during session check: $e', 'Splash');
      
      SplashScreen._isInitializing = false;
      SplashScreen._hasNavigated = true;
      
      if (mounted) {
        setState(() {
          _statusMessage = 'Ошибка проверки сессии';
          _isCheckingSession = false;
        });
        
        // При ошибке переходим на login
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          context.go('/login');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ✅ Красивая анимация иконки
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Icon(
                      Icons.chat_bubble_outline,
                      size: 50,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              'Knot Messenger',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // ✅ Индикатор загрузки
            if (_isCheckingSession)
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            // ✅ Статус сообщение
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _statusMessage,
                key: ValueKey(_statusMessage),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
