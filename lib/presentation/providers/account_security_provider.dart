import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import '../../core/utils/logger.dart';
import '../../core/services/auth_token_manager.dart';
import '../../core/di/service_locator.dart';
import 'auth_provider.dart';

/// Статус аккаунта
enum AccountStatus {
  ok,
  blocked,
  warning,
  error,
  unknown,
}

/// Данные о статусе аккаунта
class AccountStatusData {
  final AccountStatus status;
  final bool isBlocked;
  final bool hasAlerts;
  final List<SecurityAlert> alerts;
  final int suspicionScore;
  final int? remainingSeconds;
  final String? blockReason;
  final DateTime timestamp;

  AccountStatusData({
    required this.status,
    required this.isBlocked,
    required this.hasAlerts,
    required this.alerts,
    required this.suspicionScore,
    this.remainingSeconds,
    this.blockReason,
    required this.timestamp,
  });

  factory AccountStatusData.fromJson(Map<String, dynamic> json) {
    return AccountStatusData(
      status: _parseStatus(json['status'] as String?),
      isBlocked: json['is_blocked'] as bool? ?? false,
      hasAlerts: json['has_alerts'] as bool? ?? false,
      alerts: (json['alerts'] as List?)
              ?.map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
              .toList() ??
          [],
      suspicionScore: json['suspicion_score'] as int? ?? 0,
      remainingSeconds: json['remaining_seconds'] as int?,
      blockReason: json['block_reason'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String? ?? DateTime.now().toIso8601String()),
    );
  }

  static AccountStatus _parseStatus(String? status) {
    switch (status) {
      case 'ok':
        return AccountStatus.ok;
      case 'account_blocked':
      case 'ip_blocked':
        return AccountStatus.blocked;
      case 'warning':
        return AccountStatus.warning;
      case 'error':
        return AccountStatus.error;
      default:
        return AccountStatus.unknown;
    }
  }

  bool get isOk => status == AccountStatus.ok && !isBlocked;
}

/// Информация об алерте безопасности
class SecurityAlert {
  final int? alertNumber;
  final String message;
  final String severity;
  final String? type;
  final List<Map<String, dynamic>>? anomalies;
  final String? action;
  final int? blockDurationMinutes;

  SecurityAlert({
    this.alertNumber,
    required this.message,
    required this.severity,
    this.type,
    this.anomalies,
    this.action,
    this.blockDurationMinutes,
  });

  factory SecurityAlert.fromJson(Map<String, dynamic> json) {
    return SecurityAlert(
      alertNumber: json['alert_number'] as int?,
      message: json['message'] as String? ?? 'Security alert',
      severity: json['severity'] as String? ?? 'medium',
      type: json['type'] as String?,
      anomalies: (json['anomalies'] as List?)?.cast<Map<String, dynamic>>(),
      action: json['action'] as String?,
      blockDurationMinutes: json['block_duration_minutes'] as int?,
    );
  }
}

/// Notifier для управления статусом аккаунта
class AccountSecurityNotifier extends AsyncNotifier<AccountStatusData> {
  Timer? _statusCheckTimer;
  final bool _isDisposed = false;

  @override
  Future<AccountStatusData> build() async {
    // ✅ Ждем пока токен будет сохранен в SharedPreferences (максимум 10 секунд)
    int attempts = 0;
    bool hasToken = false;
    
    while (attempts < 100 && !hasToken) {
      try {
        // ✅ ИСПРАВЛЕНО: Используем AuthTokenManager вместо SharedPreferences
        final token = authTokenManager.getToken();
        if (token != null && token.isNotEmpty) {
          hasToken = true;
          break;
        }
      } catch (e) {
        AppLogger.d('Error checking token in build: $e', 'AccountSecurity');
      }
      attempts++;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    // Инициализируем таймер для проверки статуса каждые 15 секунд
    _startStatusCheckTimer();
    
    // ✅ Очищаем таймер при dispose
    ref.onDispose(() {
      _statusCheckTimer?.cancel();
    });

    // Выполняем первую проверку
    return _checkAccountStatus();
  }

  void _startStatusCheckTimer() {
    _statusCheckTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) async {
        if (!_isDisposed) {
          try {
            final newStatus = await _checkAccountStatus();
            state = AsyncValue.data(newStatus);
          } catch (e) {
            AppLogger.e('Error checking account status', 'AccountSecurity', e);
            // Не обновляем state при ошибке, используем последнее известное значение
          }
        }
      },
    );
  }

  Future<AccountStatusData> _checkAccountStatus() async {
    try {
      final authState = ref.watch(authProvider);
      
      if (authState.user == null) {
        return AccountStatusData(
          status: AccountStatus.unknown,
          isBlocked: false,
          hasAlerts: false,
          alerts: [],
          suspicionScore: 0,
          timestamp: DateTime.now(),
        );
      }

      final apiService = ref.watch(apiServiceProvider);
      
      final response = await apiService.dio.get(
        '/security/account-status',
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode == 200 && response.data is Map) {
        final statusData = AccountStatusData.fromJson(response.data as Map<String, dynamic>);
        
        // Логируем статус
        if (statusData.isBlocked) {
          AppLogger.w(
            '🚫 Account blocked: ${statusData.blockReason} (${statusData.remainingSeconds}s remaining)',
            'AccountSecurity',
          );
        } else if (statusData.hasAlerts) {
          AppLogger.w(
            '⚠️ Security alerts: ${statusData.alerts.length} alert(s)',
            'AccountSecurity',
          );
        } else {
          AppLogger.d('✅ Account status: OK', 'AccountSecurity');
        }
        
        return statusData;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        // ✅ 401/403 - токен истек или нет доступа, но это НЕ значит что аккаунт заблокирован!
        AppLogger.w(
          '⚠️ [AccountSecurity] Got ${response.statusCode} from /security/account-status, assuming account is OK',
          'AccountSecurity',
        );
        
        // Возвращаем OK статус - это просто ошибка авторизации, не блокировка
        return AccountStatusData(
          status: AccountStatus.ok,
          isBlocked: false,
          hasAlerts: false,
          alerts: [],
          suspicionScore: 0,
          timestamp: DateTime.now(),
        );
      } else if (response.statusCode == 404 || response.statusCode == 500) {
        // ✅ 404/500 - сервер недоступен, это НЕ значит что аккаунт заблокирован!
        AppLogger.w(
          '⚠️ [AccountSecurity] Got ${response.statusCode} from /security/account-status, server issue, assuming account is OK',
          'AccountSecurity',
        );
        
        // Возвращаем OK статус - это просто ошибка сервера, не блокировка
        return AccountStatusData(
          status: AccountStatus.ok,
          isBlocked: false,
          hasAlerts: false,
          alerts: [],
          suspicionScore: 0,
          timestamp: DateTime.now(),
        );
      } else {
        AppLogger.e(
          'Failed to check account status: ${response.statusCode}',
          'AccountSecurity',
        );
        
        // ✅ Любая другая ошибка - это НЕ блокировка, это ошибка запроса
        return AccountStatusData(
          status: AccountStatus.ok,
          isBlocked: false,
          hasAlerts: false,
          alerts: [],
          suspicionScore: 0,
          timestamp: DateTime.now(),
        );
      }
    } catch (e) {
      AppLogger.e('Exception checking account status', 'AccountSecurity', e);
      
      // ✅ Исключение (сеть, timeout и т.д.) - это НЕ блокировка!
      // Возвращаем OK статус, чтобы пользователь мог продолжить работу
      return AccountStatusData(
        status: AccountStatus.ok,
        isBlocked: false,
        hasAlerts: false,
        alerts: [],
        suspicionScore: 0,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Отправить запрос на отклонение алерта
  Future<bool> dismissAlert() async {
    try {
      final apiService = ref.watch(apiServiceProvider);
      
      final response = await apiService.dio.post(
        '/security/dismiss-alert',
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode == 200) {
        AppLogger.d('✅ Alert dismissed', 'AccountSecurity');
        
        // Обновляем статус
        final newStatus = await _checkAccountStatus();
        state = AsyncValue.data(newStatus);
        
        return true;
      } else {
        AppLogger.e('Failed to dismiss alert: ${response.statusCode}', 'AccountSecurity');
        return false;
      }
    } catch (e) {
      AppLogger.e('Exception dismissing alert', 'AccountSecurity', e);
      return false;
    }
  }

}

/// Провайдер для статуса аккаунта
final accountSecurityProvider = AsyncNotifierProvider<AccountSecurityNotifier, AccountStatusData>(
  () => AccountSecurityNotifier(),
);

/// Провайдер для проверки заблокирован ли аккаунт
final isAccountBlockedProvider = Provider<bool>((ref) {
  final statusAsync = ref.watch(accountSecurityProvider);
  return statusAsync.maybeWhen(
    data: (status) => status.isBlocked,
    orElse: () => false,
  );
});

/// Провайдер для получения оставшегося времени блокировки
final accountBlockRemainingSecondsProvider = Provider<int?>((ref) {
  final statusAsync = ref.watch(accountSecurityProvider);
  return statusAsync.maybeWhen(
    data: (status) => status.remainingSeconds,
    orElse: () => null,
  );
});

/// Провайдер для получения активных алертов
final accountSecurityAlertsProvider = Provider<List<SecurityAlert>>((ref) {
  final statusAsync = ref.watch(accountSecurityProvider);
  return statusAsync.maybeWhen(
    data: (status) => status.alerts,
    orElse: () => [],
  );
});

/// Провайдер для получения степени подозрительности
final accountSuspicionScoreProvider = Provider<int>((ref) {
  final statusAsync = ref.watch(accountSecurityProvider);
  return statusAsync.maybeWhen(
    data: (status) => status.suspicionScore,
    orElse: () => 0,
  );
});
