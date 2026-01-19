import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_manager.dart';
import '../../core/utils/logger.dart';

/// Модель устройства
class DeviceModel {
  final String deviceId;
  final String deviceName;
  final String deviceType;
  final DateTime? lastSeen;
  final bool isCurrent;

  DeviceModel({
    required this.deviceId,
    required this.deviceName,
    required this.deviceType,
    this.lastSeen,
    this.isCurrent = false,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      deviceId: json['device_id'] as String? ?? '',
      deviceName: json['device_name'] as String? ?? 'Unknown Device',
      deviceType: json['device_type'] as String? ?? 'unknown',
      lastSeen: json['last_seen'] != null
          ? DateTime.tryParse(json['last_seen'] as String)
          : null,
      isCurrent: json['is_current'] == true,
    );
  }
}

/// Состояние управления устройствами
class DeviceManagementState {
  final List<DeviceModel> devices;
  final bool isLoading;
  final String? error;

  DeviceManagementState({
    this.devices = const [],
    this.isLoading = false,
    this.error,
  });

  DeviceManagementState copyWith({
    List<DeviceModel>? devices,
    bool? isLoading,
    String? error,
  }) {
    return DeviceManagementState(
      devices: devices ?? this.devices,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Провайдер управления устройствами
class DeviceManagementNotifier extends StateNotifier<DeviceManagementState> {
  DeviceManagementNotifier() : super(DeviceManagementState());

  /// Загрузить список устройств (получить из сессий)
  Future<void> loadDevices() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final sessionsData = await apiManager.apiCore.get(
        path: '/sessions/',
      );

      List<DeviceModel> devices = [];
      if (sessionsData is List) {
        devices = (sessionsData)
            .map((e) => DeviceModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (sessionsData is Map) {
        final data = sessionsData as Map<String, dynamic>;
        if (data.containsKey('sessions')) {
          devices = (data['sessions'] as List)
              .map((e) => DeviceModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }

      state = state.copyWith(
        devices: devices,
        isLoading: false,
      );

      AppLogger.i('Loaded ${devices.length} devices', 'DeviceManagement');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load devices', 'DeviceManagement', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Удалить устройство
  Future<bool> removeDevice(String deviceId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.deviceManagementApi.revokeDevice(deviceId);

      // Удаляем из списка
      final updatedDevices = state.devices
          .where((d) => d.deviceId != deviceId)
          .toList();
      state = state.copyWith(
        devices: updatedDevices,
        isLoading: false,
      );

      AppLogger.i('Device removed: $deviceId', 'DeviceManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to remove device: $deviceId', 'DeviceManagement', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Получить текущее устройство
  DeviceModel? getCurrentDevice() {
    try {
      return state.devices.firstWhere((d) => d.isCurrent);
    } catch (_) {
      return null;
    }
  }

  /// Очистить ошибку
  void clearError() {
    state = state.copyWith(error: null);
  }
}

final deviceManagementProvider =
    StateNotifierProvider<DeviceManagementNotifier, DeviceManagementState>((ref) {
  return DeviceManagementNotifier();
});
