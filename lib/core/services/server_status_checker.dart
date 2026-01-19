import 'package:dio/dio.dart';
import '../utils/logger.dart';
import '../../config_fallback.dart';

/// Сервис для проверки статуса сервера и ключей
class ServerStatusChecker {
  static const String _logTag = 'ServerStatusChecker';
  
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 5),
  ));

  /// Проверяет статус сервера и ключей
  static Future<ServerStatus?> checkServerStatus() async {
    try {
      final baseUrl = ConfigFallback.httpBase;
      final response = await _dio.get('$baseUrl/server/status');
      
      if (response.statusCode == 200 && response.data != null) {
        final status = ServerStatus.fromJson(response.data);
        AppLogger.i('✅ Server status checked: ${status.status}', _logTag);
        return status;
      }
      
      AppLogger.w('⚠️ Server status check failed: ${response.statusCode}', _logTag);
      return null;
    } catch (e) {
      AppLogger.e('❌ Error checking server status: $e', _logTag);
      return null;
    }
  }

  /// Проверяет изменились ли ключи сервера
  static Future<bool> haveKeysChanged(String? lastPublicHash, String? lastPrivateHash) async {
    try {
      final status = await checkServerStatus();
      if (status == null) return false;
      
      final currentPublicHash = status.jwtKeys?.publicHash;
      final currentPrivateHash = status.jwtKeys?.privateHash;
      
      if (lastPublicHash != null && lastPrivateHash != null) {
        final keysChanged = (currentPublicHash != lastPublicHash) || 
                           (currentPrivateHash != lastPrivateHash);
        
        if (keysChanged) {
          AppLogger.w('⚠️ Server keys have changed!', _logTag);
          AppLogger.w('   Old public: $lastPublicHash, new: $currentPublicHash', _logTag);
          AppLogger.w('   Old private: $lastPrivateHash, new: $currentPrivateHash', _logTag);
        }
        
        return keysChanged;
      }
      
      return false;
    } catch (e) {
      AppLogger.e('❌ Error checking key changes: $e', _logTag);
      return false;
    }
  }
}

/// Модель статуса сервера
class ServerStatus {
  final String status;
  final String serverVersion;
  final int timestamp;
  final JwtKeysInfo? jwtKeys;
  final RedisInfo? redis;
  final String message;

  ServerStatus({
    required this.status,
    required this.serverVersion,
    required this.timestamp,
    this.jwtKeys,
    this.redis,
    required this.message,
  });

  factory ServerStatus.fromJson(Map<String, dynamic> json) {
    return ServerStatus(
      status: json['status'] ?? 'unknown',
      serverVersion: json['server_version'] ?? 'unknown',
      timestamp: json['timestamp'] ?? 0,
      jwtKeys: json['jwt_keys'] != null ? JwtKeysInfo.fromJson(json['jwt_keys']) : null,
      redis: json['redis'] != null ? RedisInfo.fromJson(json['redis']) : null,
      message: json['message'] ?? '',
    );
  }
}

/// Информация о JWT ключах
class JwtKeysInfo {
  final String directory;
  final String publicHash;
  final String privateHash;
  final bool keysLoaded;

  JwtKeysInfo({
    required this.directory,
    required this.publicHash,
    required this.privateHash,
    required this.keysLoaded,
  });

  factory JwtKeysInfo.fromJson(Map<String, dynamic> json) {
    return JwtKeysInfo(
      directory: json['directory'] ?? '',
      publicHash: json['public_hash'] ?? '',
      privateHash: json['private_hash'] ?? '',
      keysLoaded: json['keys_loaded'] ?? false,
    );
  }
}

/// Информация о Redis
class RedisInfo {
  final String status;
  final String keysBackup;

  RedisInfo({
    required this.status,
    required this.keysBackup,
  });

  factory RedisInfo.fromJson(Map<String, dynamic> json) {
    return RedisInfo(
      status: json['status'] ?? 'unknown',
      keysBackup: json['keys_backup'] ?? 'unknown',
    );
  }
}