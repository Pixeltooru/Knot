import '../utils/logger.dart';
import 'api_core.dart';

/// API для WebRTC (получение ICE серверов)
class WebRtcApi {
  static const String _tag = 'WebRtcApi';
  
  final ApiCore _apiCore;

  WebRtcApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Получить список ICE серверов для WebRTC
  /// ICE серверы используются для установления P2P соединения между клиентами
  Future<Map<String, dynamic>> getIceServers() async {
    try {
      AppLogger.d('🌐 Fetching ICE servers for WebRTC', _tag);
      
      final response = await _apiCore.get(
        path: '/ice_servers',
      );

      AppLogger.i('✅ ICE servers fetched successfully', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error fetching ICE servers: $e', _tag);
      rethrow;
    }
  }

  /// Получить список STUN серверов
  /// STUN используется для определения публичного IP адреса
  Future<List<String>> getStunServers() async {
    try {
      final response = await getIceServers();
      
      if (response.containsKey('stun_servers')) {
        final stunServers = List<String>.from(response['stun_servers'] as List);
        AppLogger.d('✅ STUN servers: ${stunServers.length} found', _tag);
        return stunServers;
      }
      
      return [];
    } catch (e) {
      AppLogger.e('Error getting STUN servers: $e', _tag);
      rethrow;
    }
  }

  /// Получить список TURN серверов
  /// TURN используется как relay сервер когда прямое соединение невозможно
  Future<List<Map<String, dynamic>>> getTurnServers() async {
    try {
      final response = await getIceServers();
      
      if (response.containsKey('turn_servers')) {
        final turnServers = (response['turn_servers'] as List)
            .map((e) => e as Map<String, dynamic>)
            .toList();
        AppLogger.d('✅ TURN servers: ${turnServers.length} found', _tag);
        return turnServers;
      }
      
      return [];
    } catch (e) {
      AppLogger.e('Error getting TURN servers: $e', _tag);
      rethrow;
    }
  }
}
