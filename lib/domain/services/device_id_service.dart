import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'storage_service.dart';
import 'persistent_device_id_service.dart';
import '../../core/utils/logger.dart';

class DeviceIdInfo {
  final String deviceId;
  final String publicId;
  final String secretId;
  final String fingerprintHash;

  DeviceIdInfo({
    required this.deviceId,
    required this.publicId,
    required this.secretId,
    required this.fingerprintHash,
  });
}

class DeviceIdService {
  DeviceIdService(this.storage);

  static const String _tag = 'DeviceIdService';

  final StorageServiceExtended storage;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  Future<DeviceIdInfo> ensureIds() async {
    final fingerprint = await _buildHardwareFingerprint();
    final fingerprintHash = _hash(fingerprint);

    // ✅ ИСПРАВЛЕНИЕ #16: Используем persistent device_id сервис
    // Это гарантирует что device_id будет одинаковым при каждом запуске приложения
    final persistentDeviceIdService = PersistentDeviceIdService(storage);
    final deviceId = await persistentDeviceIdService.getOrGenerateDeviceId();
    
    var publicId = await storage.getDevicePublicId();
    var secretId = await storage.getDeviceSecretId();

    if (secretId == null || secretId.isEmpty) {
      final random = Random.secure();
      final bytes = List<int>.generate(32, (_) => random.nextInt(256));
      secretId = base64Url.encode(bytes);
      try {
        await storage.saveDeviceSecretId(secretId);
        AppLogger.d('Device secret ID generated', _tag);
      } catch (e) {
        AppLogger.e('Failed to save device secret ID', _tag, e);
      }
    }

    if (publicId == null || publicId.isEmpty) {
      final digest = sha256.convert(utf8.encode('$fingerprintHash|$deviceId'));
      publicId = digest.toString();
      try {
        await storage.saveDevicePublicId(publicId);
        AppLogger.d('Device public ID generated', _tag);
      } catch (e) {
        AppLogger.e('Failed to save device public ID', _tag, e);
      }
    }

    try {
      await storage.saveData('device_hw_fingerprint_sha256', fingerprintHash);
    } catch (e) {
      AppLogger.e('Failed to cache hardware fingerprint hash', _tag, e);
    }

    return DeviceIdInfo(
      deviceId: deviceId,
      publicId: publicId,
      secretId: secretId,
      fingerprintHash: fingerprintHash,
    );
  }

  Future<String> _buildHardwareFingerprint() async {
    final buffer = StringBuffer();
    buffer.write(defaultTargetPlatform.toString());

    try {
      // На Web платформе используем простой fingerprint
      if (kIsWeb) {
        buffer.write('|web|browser');
        return buffer.toString();
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await _deviceInfo.androidInfo;
          buffer
            ..write('|android|')
            ..write(info.brand)
            ..write('|')
            ..write(info.device)
            ..write('|')
            ..write(info.model)
            ..write('|')
            ..write(info.id)
            ..write('|')
            ..write(info.hardware);
          break;
        case TargetPlatform.windows:
          final info = await _deviceInfo.windowsInfo;
          buffer
            ..write('|windows|')
            ..write(info.computerName)
            ..write('|')
            ..write(info.numberOfCores)
            ..write('|')
            ..write(info.systemMemoryInMegabytes)
            ..write('|')
            ..write(info.userName);
          break;
        case TargetPlatform.iOS:
          final info = await _deviceInfo.iosInfo;
          buffer
            ..write('|ios|')
            ..write(info.model)
            ..write('|')
            ..write(info.systemVersion);
          break;
        case TargetPlatform.macOS:
          final info = await _deviceInfo.macOsInfo;
          buffer
            ..write('|macos|')
            ..write(info.computerName)
            ..write('|')
            ..write(info.osRelease);
          break;
        case TargetPlatform.linux:
          final info = await _deviceInfo.linuxInfo;
          buffer
            ..write('|linux|')
            ..write(info.name)
            ..write('|')
            ..write(info.version);
          break;
        default:
          buffer.write('|unknown|device');
          break;
      }
    } catch (e) {
      AppLogger.w('Failed to collect hardware fingerprint', _tag, e);
      buffer.write('|error|${e.runtimeType}');
    }

    return buffer.toString();
  }

  String _hash(String input) {
    final bytes = utf8.encode(input);
    return sha256.convert(bytes).toString();
  }

  /// Получить device ID (для совместимости)
  Future<String> getDeviceId() async {
    final ids = await ensureIds();
    return ids.deviceId;
  }
}
