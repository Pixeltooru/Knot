import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../domain/services/webrtc_service.dart' as webrtc;
import '../../core/socket/mhp2_socket_service.dart';
import '../../core/utils/logger.dart';

/// Состояние звонка (синхронизировано с WebRTC service)
enum CallStatus {
  idle,
  incoming,
  outgoing,
  connecting,
  connected,
  reconnecting,
  ended,
  failed,
}

/// Причина завершения звонка
enum CallEndReason {
  normal,
  rejected,
  busy,
  timeout,
  networkError,
  cancelled,
}

/// Состояние провайдера звонков
class CallState {
  final CallStatus status;
  final String? callerId;
  final String? calleeId;
  final String? callId;
  final bool isVideoCall;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;
  final bool isSpeakerEnabled;
  final MediaStream? remoteStream;
  final MediaStream? localStream;
  final String? error;
  final CallEndReason? endReason;
  final Map<String, dynamic>? incomingOffer;
  final Duration? callDuration;
  final webrtc.CallQualityStats? qualityStats;

  CallState({
    this.status = CallStatus.idle,
    this.callerId,
    this.calleeId,
    this.callId,
    this.isVideoCall = false,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.isSpeakerEnabled = true,
    this.remoteStream,
    this.localStream,
    this.error,
    this.endReason,
    this.incomingOffer,
    this.callDuration,
    this.qualityStats,
  });

  CallState copyWith({
    CallStatus? status,
    String? callerId,
    String? calleeId,
    String? callId,
    bool? isVideoCall,
    bool? isMicrophoneEnabled,
    bool? isCameraEnabled,
    bool? isSpeakerEnabled,
    MediaStream? remoteStream,
    MediaStream? localStream,
    String? error,
    CallEndReason? endReason,
    Map<String, dynamic>? incomingOffer,
    Duration? callDuration,
    webrtc.CallQualityStats? qualityStats,
  }) {
    return CallState(
      status: status ?? this.status,
      callerId: callerId ?? this.callerId,
      calleeId: calleeId ?? this.calleeId,
      callId: callId ?? this.callId,
      isVideoCall: isVideoCall ?? this.isVideoCall,
      isMicrophoneEnabled: isMicrophoneEnabled ?? this.isMicrophoneEnabled,
      isCameraEnabled: isCameraEnabled ?? this.isCameraEnabled,
      isSpeakerEnabled: isSpeakerEnabled ?? this.isSpeakerEnabled,
      remoteStream: remoteStream ?? this.remoteStream,
      localStream: localStream ?? this.localStream,
      error: error,
      endReason: endReason ?? this.endReason,
      incomingOffer: incomingOffer ?? this.incomingOffer,
      callDuration: callDuration ?? this.callDuration,
      qualityStats: qualityStats ?? this.qualityStats,
    );
  }

  bool get isInCall => status == CallStatus.connected ||
                       status == CallStatus.connecting ||
                       status == CallStatus.reconnecting;
  
  bool get canAccept => status == CallStatus.incoming;
  bool get canReject => status == CallStatus.incoming;
  bool get canEndCall => isInCall || status == CallStatus.outgoing;
}

/// Провайдер управления звонками с расширенной функциональностью
class CallNotifier extends StateNotifier<CallState> {
  final webrtc.WebRTCService _webrtcService;
  final MHP2SocketService _socketService;
  StreamSubscription? _remoteStreamSubscription;
  StreamSubscription? _callSignalSubscription;
  StreamSubscription? _callStateSubscription;
  StreamSubscription? _qualityStatsSubscription;
  Timer? _durationTimer;

  CallNotifier(webrtc.WebRTCService webrtcService)
      : _webrtcService = webrtcService,
        _socketService = MHP2SocketService.instance,
        super(CallState()) {
    _initializeCallHandling();
  }

  /// Инициализация обработки входящих звонков
  void _initializeCallHandling() {
    // Слушаем входящие call signals через socket
    _callSignalSubscription = _socketService.messageStream
        .where((msg) => msg['type'] == 'call_signal')
        .listen(_handleCallSignal);

    // Слушаем удаленный поток
    _remoteStreamSubscription = _webrtcService.remoteStream.listen((stream) {
      state = state.copyWith(
        remoteStream: stream,
        localStream: _webrtcService.getLocalStream(),
      );
    });
    
    // ✅ НОВОЕ: Слушаем изменения состояния звонка от WebRTC service
    _callStateSubscription = _webrtcService.callStateStream.listen((webrtcCallState) {
      _handleWebRTCStateChange(webrtcCallState);
    });
    
    // ✅ НОВОЕ: Слушаем статистику качества
    _qualityStatsSubscription = _webrtcService.qualityStatsStream.listen((stats) {
      state = state.copyWith(qualityStats: stats);
    });

    AppLogger.i('Call handling initialized with quality monitoring', 'Call');
  }
  
  /// ✅ НОВОЕ: Обработка изменения состояния WebRTC
  void _handleWebRTCStateChange(webrtc.CallState webrtcState) {
    switch (webrtcState) {
      case webrtc.CallState.idle:
        _stopDurationTimer();
        state = CallState();
        break;
      case webrtc.CallState.connecting:
        state = state.copyWith(status: CallStatus.connecting);
        break;
      case webrtc.CallState.connected:
        _startDurationTimer();
        state = state.copyWith(status: CallStatus.connected);
        break;
      case webrtc.CallState.reconnecting:
        state = state.copyWith(status: CallStatus.reconnecting);
        break;
      case webrtc.CallState.ended:
        _stopDurationTimer();
        state = state.copyWith(status: CallStatus.ended);
        break;
      case webrtc.CallState.failed:
        _stopDurationTimer();
        state = state.copyWith(status: CallStatus.failed);
        break;
      default:
        break;
    }
  }
  
  /// ✅ НОВОЕ: Запуск таймера длительности звонка
  void _startDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final duration = _webrtcService.callDuration;
      if (duration != null) {
        state = state.copyWith(callDuration: duration);
      }
    });
  }
  
  /// ✅ НОВОЕ: Остановка таймера длительности
  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  /// Обработка входящих call signals
  void _handleCallSignal(Map<String, dynamic> message) {
    try {
      final from = message['from']?.toString();
      final payload = message['payload'] as Map<String, dynamic>?;

      if (payload == null || from == null) {
        AppLogger.w('Invalid call signal received', 'Call');
        return;
      }

      final signal = payload['signal'] as String?;

      AppLogger.i('📞 Received call signal: $signal from $from', 'Call');

      switch (signal) {
        case 'offer':
          _handleIncomingCall(from, payload);
          break;
        case 'answer':
          _handleAnswer(payload);
          break;
        case 'candidate':
          _handleIceCandidate(payload);
          break;
        case 'candidates_batch':
          _handleIceCandidatesBatch(payload);
          break;
        case 'end':
          // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: НЕ вызываем endCall() который отправит end обратно!
          // Это вызывало бесконечный цикл end сигналов
          _handleRemoteEnd(payload);
          break;
        default:
          AppLogger.w('Unknown call signal: $signal', 'Call');
      }
    } catch (e, stackTrace) {
      AppLogger.e('Error handling call signal', 'Call', e, stackTrace);
    }
  }

  /// Обработка входящего звонка
  void _handleIncomingCall(String callerId, Map<String, dynamic> payload) {
    final sdp = payload['sdp'] as String?;
    if (sdp == null) {
      AppLogger.w('Offer without SDP', 'Call');
      return;
    }
    
    // ✅ ИСПРАВЛЕНИЕ: Игнорируем входящий звонок если уже в звонке
    if (state.status != CallStatus.idle && state.status != CallStatus.ended) {
      AppLogger.w('⚠️ Ignoring incoming call - already in call (status: ${state.status})', 'Call');
      // Отправляем сигнал "занято"
      _webrtcService.sendBusy(payload['callId'] ?? '', callerId);
      return;
    }

    // ✅ Определяем тип звонка: сначала из callType, потом из SDP
    bool isVideo = false;
    
    // Проверяем callType в payload (приоритет 1)
    if (payload.containsKey('callType')) {
      isVideo = payload['callType'] == 'video';
      AppLogger.d('✅ Call type from payload: ${payload['callType']}', 'Call');
    } else {
      // Fallback: определяем по SDP (приоритет 2)
      final hasVideo = sdp.contains('m=video');
      final hasVideoSend = sdp.contains('a=sendrecv') || sdp.contains('a=sendonly');
      isVideo = hasVideo && hasVideoSend;
      AppLogger.d('📊 Call type from SDP: ${isVideo ? 'video' : 'audio'}', 'Call');
    }

    // ✅ Сохраняем offer для использования при acceptCall
    state = state.copyWith(
      status: CallStatus.incoming,
      callerId: callerId,
      isVideoCall: isVideo,
      incomingOffer: payload, // Сохраняем весь payload с SDP
    );

    AppLogger.i('📞 Incoming ${isVideo ? 'VIDEO' : 'AUDIO'} call from $callerId', 'Call');
  }

  /// Обработка ответа на звонок
  void _handleAnswer(Map<String, dynamic> payload) async {
    try {
      final sdp = payload['sdp'] as String?;
      if (sdp == null) {
        AppLogger.w('Answer without SDP', 'Call');
        return;
      }
      
      // ✅ ИСПРАВЛЕНИЕ: Проверяем что мы в состоянии ожидания ответа
      if (state.status != CallStatus.outgoing && state.status != CallStatus.connecting) {
        AppLogger.w('⚠️ Ignoring answer - not in outgoing/connecting state (current: ${state.status})', 'Call');
        return;
      }

      // ✅ Устанавливаем состояние connecting перед обработкой
      state = state.copyWith(status: CallStatus.connecting);
      
      await _webrtcService.handleAnswer({'sdp': sdp, 'type': 'answer'});
      
      // ✅ Состояние connected будет установлено через _handleWebRTCStateChange
      // когда ICE соединение будет установлено
      AppLogger.i('✅ Answer processed, waiting for ICE connection', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Error handling answer', 'Call', e, stackTrace);
      // ✅ Не устанавливаем ошибку если это дубликат answer
      if (!e.toString().contains('stable')) {
        state = state.copyWith(error: e.toString());
      }
    }
  }

  /// Обработка ICE кандидата
  void _handleIceCandidate(Map<String, dynamic> payload) async {
    try {
      final candidateStr = payload['candidate'] as String?;
      final sdpMid = payload['sdpMid'] as String?;
      final sdpMLineIndex = payload['sdpMLineIndex'] as int?;
      
      if (candidateStr == null) {
        return;
      }

      // Формируем Map для WebRTC service
      final candidateMap = {
        'candidate': candidateStr,
        'sdpMid': sdpMid,
        'sdpMLineIndex': sdpMLineIndex,
      };

      await _webrtcService.handleIceCandidate(candidateMap);
      AppLogger.d('🧊 ICE candidate added', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Error handling ICE candidate', 'Call', e, stackTrace);
    }
  }

  /// Обработка batch ICE кандидатов
  void _handleIceCandidatesBatch(Map<String, dynamic> payload) async {
    try {
      final candidates = payload['candidates'] as List?;
      
      if (candidates == null || candidates.isEmpty) {
        AppLogger.w('Empty candidates batch', 'Call');
        return;
      }

      AppLogger.d('🧊 Processing ${candidates.length} ICE candidates', 'Call');
      
      for (final candidate in candidates) {
        if (candidate is Map<String, dynamic>) {
          await _webrtcService.handleIceCandidate(candidate);
        }
      }
      
      AppLogger.d('✅ Processed ${candidates.length} ICE candidates', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Error handling ICE candidates batch', 'Call', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Обработка удаленного завершения звонка (без отправки end обратно!)
  void _handleRemoteEnd(Map<String, dynamic> payload) {
    _stopDurationTimer();
    
    final reason = payload['reason'] as String?;
    CallEndReason endReason;
    
    switch (reason) {
      case 'rejected':
        endReason = CallEndReason.rejected;
        break;
      case 'busy':
        endReason = CallEndReason.busy;
        break;
      case 'timeout':
        endReason = CallEndReason.timeout;
        break;
      case 'cancelled':
        endReason = CallEndReason.cancelled;
        break;
      default:
        endReason = CallEndReason.normal;
    }
    
    state = state.copyWith(
      status: CallStatus.ended,
      endReason: endReason,
    );
    
    AppLogger.i('📴 Call ended by remote (reason: ${endReason.name})', 'Call');
    
    // Сбрасываем состояние через небольшую задержку
    Future.delayed(const Duration(seconds: 2), () {
      if (state.status == CallStatus.ended) {
        state = CallState();
      }
    });
  }

  /// Начать аудио звонок
  Future<String?> startAudioCall(String targetId) async {
    try {
      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Проверяем Socket.IO соединение перед звонком
      if (!_socketService.isConnected) {
        AppLogger.e('❌ [CALL] Cannot start call: Socket.IO not connected', 'Call');
        state = state.copyWith(
          status: CallStatus.failed,
          error: 'Нет подключения к серверу',
        );
        return null;
      }
      
      state = state.copyWith(
        status: CallStatus.outgoing,
        calleeId: targetId,
        isVideoCall: false,
      );

      final callId = await _webrtcService.startAudioCall(targetId);
      
      state = state.copyWith(
        status: CallStatus.connecting,
        callId: callId,
      );
      AppLogger.i('📞 Audio call started to $targetId (callId: $callId)', 'Call');
      
      return callId;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to start audio call', 'Call', e, stackTrace);
      state = state.copyWith(
        status: CallStatus.failed,
        error: e.toString(),
      );
      return null;
    }
  }

  /// Начать видео звонок
  Future<String?> startVideoCall(String targetId) async {
    try {
      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Проверяем Socket.IO соединение перед звонком
      if (!_socketService.isConnected) {
        AppLogger.e('❌ [CALL] Cannot start call: Socket.IO not connected', 'Call');
        state = state.copyWith(
          status: CallStatus.failed,
          error: 'Нет подключения к серверу',
        );
        return null;
      }
      
      state = state.copyWith(
        status: CallStatus.outgoing,
        calleeId: targetId,
        isVideoCall: true,
      );

      final callId = await _webrtcService.startVideoCall(targetId);
      
      state = state.copyWith(
        status: CallStatus.connecting,
        callId: callId,
      );
      AppLogger.i('📹 Video call started to $targetId (callId: $callId)', 'Call');
      
      return callId;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to start video call', 'Call', e, stackTrace);
      state = state.copyWith(
        status: CallStatus.failed,
        error: e.toString(),
      );
      return null;
    }
  }

  /// Принять входящий звонок
  Future<void> acceptCall() async {
    if (state.status != CallStatus.incoming) {
      AppLogger.w('No incoming call to accept', 'Call');
      return;
    }

    if (state.incomingOffer == null) {
      AppLogger.w('No incoming offer to accept', 'Call');
      return;
    }

    try {
      state = state.copyWith(status: CallStatus.connecting);
      
      // Инициализируем WebRTC service если не инициализирован
      if (!_webrtcService.isInitialized) {
        AppLogger.w('WebRTC service not initialized, call may fail', 'Call');
      }
      
      // Обрабатываем offer (WebRTC service создаст локальный поток внутри)
      await _webrtcService.handleOffer(state.incomingOffer!);
      
      state = state.copyWith(status: CallStatus.connected);
      AppLogger.i('✅ Call accepted and connected', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to accept call', 'Call', e, stackTrace);
      state = state.copyWith(
        status: CallStatus.ended,
        error: e.toString(),
      );
    }
  }

  /// Отклонить входящий звонок
  Future<void> rejectCall() async {
    if (state.status != CallStatus.incoming) {
      AppLogger.w('No incoming call to reject', 'Call');
      return;
    }

    try {
      final callId = state.callId ?? state.incomingOffer?['callId'];
      final callerId = state.callerId;
      
      if (callId != null && callerId != null) {
        await _webrtcService.rejectCall(callId, callerId);
      }
      
      state = state.copyWith(
        status: CallStatus.ended,
        endReason: CallEndReason.rejected,
      );
      AppLogger.i('❌ Call rejected', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Error rejecting call', 'Call', e, stackTrace);
      state = CallState();
    }
  }
  
  /// ✅ НОВОЕ: Отправить сигнал "занято"
  Future<void> sendBusy() async {
    if (state.status != CallStatus.incoming) {
      return;
    }
    
    try {
      final callId = state.callId ?? state.incomingOffer?['callId'];
      final callerId = state.callerId;
      
      if (callId != null && callerId != null) {
        await _webrtcService.sendBusy(callId, callerId);
      }
      
      state = state.copyWith(
        status: CallStatus.ended,
        endReason: CallEndReason.busy,
      );
      AppLogger.i('📞 Sent busy signal', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Error sending busy signal', 'Call', e, stackTrace);
    }
  }

  /// Завершить звонок
  Future<void> endCall({CallEndReason reason = CallEndReason.normal}) async {
    try {
      _stopDurationTimer();
      
      // Конвертируем CallEndReason в WebRTC CallEndReason
      final webrtcReason = _convertToWebRTCReason(reason);
      await _webrtcService.endCall(reason: webrtcReason);
      
      state = state.copyWith(
        status: CallStatus.ended,
        endReason: reason,
      );
      AppLogger.i('📴 Call ended (reason: ${reason.name})', 'Call');
      
      // Сбрасываем состояние через небольшую задержку
      Future.delayed(const Duration(seconds: 2), () {
        if (state.status == CallStatus.ended) {
          state = CallState();
        }
      });
    } catch (e, stackTrace) {
      AppLogger.e('Error ending call', 'Call', e, stackTrace);
      state = CallState();
    }
  }
  
  /// Конвертация причины завершения в тип WebRTC
  webrtc.CallEndReason _convertToWebRTCReason(CallEndReason reason) {
    switch (reason) {
      case CallEndReason.normal:
        return webrtc.CallEndReason.normal;
      case CallEndReason.rejected:
        return webrtc.CallEndReason.rejected;
      case CallEndReason.busy:
        return webrtc.CallEndReason.busy;
      case CallEndReason.timeout:
        return webrtc.CallEndReason.timeout;
      case CallEndReason.networkError:
        return webrtc.CallEndReason.networkError;
      case CallEndReason.cancelled:
        return webrtc.CallEndReason.cancelled;
    }
  }

  /// Переключить микрофон
  void toggleMicrophone() {
    final newState = !state.isMicrophoneEnabled;
    _webrtcService.toggleMicrophone(newState);
    state = state.copyWith(isMicrophoneEnabled: newState);
  }

  /// Переключить камеру
  void toggleCamera() {
    final newState = !state.isCameraEnabled;
    _webrtcService.toggleCamera(newState);
    state = state.copyWith(isCameraEnabled: newState);
  }

  /// Получить локальный поток
  MediaStream? getLocalStream() {
    return _webrtcService.getLocalStream();
  }

  /// Переключить микрофон (алиас для toggleMicrophone)
  void toggleMute() {
    toggleMicrophone();
  }

  /// Переключить динамик
  Future<void> toggleSpeaker() async {
    final newState = !state.isSpeakerEnabled;
    
    try {
      // Используем platform channel для переключения динамика
      const platform = MethodChannel('ru.pixeltoo.mlo/audio');
      await platform.invokeMethod('setSpeakerphoneOn', {'enabled': newState});
      
      // Также используем встроенный метод flutter_webrtc если доступен
      await Helper.setSpeakerphoneOn(newState);
      
      state = state.copyWith(isSpeakerEnabled: newState);
      AppLogger.i('🔊 Speaker ${newState ? 'enabled' : 'disabled'}', 'Call');
    } catch (e) {
      // Fallback: пробуем только через flutter_webrtc
      try {
        await Helper.setSpeakerphoneOn(newState);
        state = state.copyWith(isSpeakerEnabled: newState);
        AppLogger.i('🔊 Speaker ${newState ? 'enabled' : 'disabled'} (fallback)', 'Call');
      } catch (e2) {
        AppLogger.e('Failed to toggle speaker', 'Call', e2);
        // Всё равно обновляем UI состояние
        state = state.copyWith(isSpeakerEnabled: newState);
      }
    }
  }

  /// Переключить видео (алиас для toggleCamera)
  void toggleVideo() {
    toggleCamera();
  }
  
  /// ✅ НОВОЕ: Переключить камеру (фронтальная/задняя)
  Future<void> switchCamera() async {
    try {
      await _webrtcService.switchCamera();
      AppLogger.i('📷 Camera switched', 'Call');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to switch camera', 'Call', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Получить историю звонков
  Future<List<Map<String, dynamic>>> getCallHistory({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      return await _webrtcService.getCallHistory(limit: limit, offset: offset);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get call history', 'Call', e, stackTrace);
      return [];
    }
  }
  
  /// ✅ НОВОЕ: Форматирование длительности звонка
  String formatDuration(Duration? duration) {
    if (duration == null) return '00:00';
    
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _callSignalSubscription?.cancel();
    _remoteStreamSubscription?.cancel();
    _callStateSubscription?.cancel();
    _qualityStatsSubscription?.cancel();
    _durationTimer?.cancel();
    super.dispose();
  }
}

/// Провайдер звонков
final callProvider = StateNotifierProvider<CallNotifier, CallState>((ref) {
  throw UnimplementedError('CallProvider should be overridden in main.dart');
});
