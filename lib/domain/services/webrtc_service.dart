import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
// socket.io client
import '../../data/remote/api_service.dart';
import '../services/storage_service.dart';
import '../../core/utils/logger.dart';
import '../../core/socket/mhp2_socket_service.dart';

/// Состояние звонка
enum CallState {
  idle,
  initiating,
  ringing,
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
  mediaError,
  cancelled,
}

/// Статистика качества звонка
class CallQualityStats {
  final double? packetLoss;
  final int? jitter;
  final int? roundTripTime;
  final int? bitrate;
  final String? codec;
  final DateTime timestamp;
  
  CallQualityStats({
    this.packetLoss,
    this.jitter,
    this.roundTripTime,
    this.bitrate,
    this.codec,
    required this.timestamp,
  });
  
  Map<String, dynamic> toJson() => {
    'packetLoss': packetLoss,
    'jitter': jitter,
    'roundTripTime': roundTripTime,
    'bitrate': bitrate,
    'codec': codec,
    'timestamp': timestamp.toIso8601String(),
  };
}

/// WebRTC Service for handling audio/video calls with encryption
class WebRTCService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  
  MHP2SocketService? _socketService;
  ApiService? _apiClient;
  StorageServiceExtended? _storageService;
  
  final _remoteStreamController = StreamController<MediaStream>.broadcast();
  Stream<MediaStream> get remoteStream => _remoteStreamController.stream;
  
  // ✅ НОВОЕ: Контроллер состояния звонка
  final _callStateController = StreamController<CallState>.broadcast();
  Stream<CallState> get callStateStream => _callStateController.stream;
  CallState _currentCallState = CallState.idle;
  CallState get currentCallState => _currentCallState;
  
  // ✅ НОВОЕ: Контроллер статистики качества
  final _qualityStatsController = StreamController<CallQualityStats>.broadcast();
  Stream<CallQualityStats> get qualityStatsStream => _qualityStatsController.stream;
  Timer? _statsTimer;
  
  String? _currentCallTargetId;
  String? _currentCallId;
  bool _isInitialized = false;
  DateTime? _callStartTime;
  
  // ICE candidates batching
  final List<Map<String, dynamic>> _iceCandidatesBuffer = [];
  Timer? _iceBatchTimer;
  bool _iceGatheringComplete = false;
  
  // ✅ НОВОЕ: Reconnection handling
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 3;
  Timer? _reconnectTimer;
  
  // ✅ НОВОЕ: Call timeout
  Timer? _callTimeoutTimer;
  static const Duration _callTimeout = Duration(seconds: 60);
  
  // ✅ НОВОЕ: Кеш ICE серверов с времён кеширования
  List<Map<String, dynamic>>? _cachedIceServers;
  DateTime? _iceServersCacheTime;
  static const Duration _iceServersCacheDuration = Duration(hours: 1);
  
  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
  
  /// Get current call ID
  String? get currentCallId => _currentCallId;
  
  /// Get call duration
  Duration? get callDuration {
    if (_callStartTime == null) return null;
    return DateTime.now().difference(_callStartTime!);
  }
  /// ✅ ОБНОВЛЕНО: WebRTC configuration - получает серверы с сервера
  /// TURN серверы необходимы для NAT traversal когда STUN не работает
  /// Загружается динамически с сервера по API с кешированием на 1 час
  Future<Map<String, dynamic>> get _configuration async => {
    'iceServers': await _getIceServers(),
    // ✅ ICE transport policy
    'iceTransportPolicy': 'all', // 'all' или 'relay' (только TURN)
    'bundlePolicy': 'max-bundle',
    'rtcpMuxPolicy': 'require',
    'sdpSemantics': 'unified-plan',
  };
  
  final Map<String, dynamic> _offerSdpConstraints = {
    'mandatory': {
      'OfferToReceiveAudio': true,
      'OfferToReceiveVideo': true,
    },
    'optional': [
      {'DtlsSrtpKeyAgreement': true}, // ✅ DTLS для шифрования
    ],
  };
  
  /// ✅ НОВОЕ: Получить ICE серверы с сервера с кешированием
  Future<List<Map<String, dynamic>>> _getIceServers() async {
    try {
      // Проверяем кеш
      if (_cachedIceServers != null && _iceServersCacheTime != null) {
        final cacheAge = DateTime.now().difference(_iceServersCacheTime!);
        if (cacheAge < _iceServersCacheDuration) {
          AppLogger.d('📡 Using cached ICE servers (age: ${cacheAge.inMinutes}m)', 'WebRTC');
          return _cachedIceServers!;
        }
      }
      
      // Получаем с сервера
      if (_apiClient == null) {
        AppLogger.w('API client not initialized, using fallback STUN servers', 'WebRTC');
        return _getFallbackIceServers();
      }
      
      try {
        final response = await _apiClient!.dio.get('/ice_servers').timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw TimeoutException('ICE servers request timeout');
          },
        );
        
        if (response.statusCode == 200) {
          final data = response.data as Map<String, dynamic>?;
          final servers = data?['ice_servers'] as List?;
          
          if (servers != null && servers.isNotEmpty) {
            _cachedIceServers = List<Map<String, dynamic>>.from(
              servers.map((s) => Map<String, dynamic>.from(s as Map))
            );
            _iceServersCacheTime = DateTime.now();
            
            AppLogger.i('✅ Loaded ${_cachedIceServers!.length} ICE servers from API', 'WebRTC');
            return _cachedIceServers!;
          }
        }
      } on TimeoutException catch (e) {
        AppLogger.w('⏱️ ICE servers request timeout: $e', 'WebRTC');
      } catch (e) {
        AppLogger.w('Failed to get ICE servers from API: $e', 'WebRTC');
      }
      
      // Fallback на базовые STUN серверы
      AppLogger.w('⚠️ Using fallback STUN servers', 'WebRTC');
      _cachedIceServers = _getFallbackIceServers();
      _iceServersCacheTime = DateTime.now();
      return _cachedIceServers!;
      
    } catch (e, stackTrace) {
      AppLogger.e('Error getting ICE servers', 'WebRTC', e, stackTrace);
      return _getFallbackIceServers();
    }
  }
  
  /// ✅ НОВОЕ: Fallback ICE серверы - базовые STUN серверы
  List<Map<String, dynamic>> _getFallbackIceServers() {
    return [
      // STUN серверы (бесплатные, для простых случаев)
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {'urls': 'stun:stun3.l.google.com:19302'},
      {'urls': 'stun:stun4.l.google.com:19302'},
    ];
  }
  
  /// Initialize WebRTC service
  Future<void> initialize({
    required MHP2SocketService socketService,
    required ApiService apiClient,
    required StorageServiceExtended storageService,
  }) async {
    try {
      _socketService = socketService;
      _apiClient = apiClient;
      _storageService = storageService;
      _isInitialized = true;
      
      AppLogger.i('WebRTC service initialized with server-based ICE configuration', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize WebRTC', 'WebRTC', e, stackTrace);
      rethrow;
    }
  }
  
  /// ✅ НОВОЕ: Set call state and notify listeners
  void _setCallState(CallState state) {
    if (_currentCallState != state) {
      _currentCallState = state;
      _callStateController.add(state);
      AppLogger.i('📞 Call state changed: $state', 'WebRTC');
    }
  }
  
  /// ✅ ОБНОВЛЕНО: Start audio call with proper state management
  Future<String> startAudioCall(String targetId) async {
    try {
      if (_currentCallState != CallState.idle) {
        throw Exception('Cannot start call: already in call');
      }
      
      _setCallState(CallState.initiating);
      _currentCallTargetId = targetId;
      _currentCallId = _generateCallId();
      _answerHandled = false;  // ✅ Сбрасываем флаг для нового звонка
      
      // ✅ НОВОЕ: Start call timeout
      _startCallTimeout();
      
      // Create local stream (audio only)
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
      
      // Create peer connection
      await _createPeerConnection();
      
      // Add local stream to peer connection
      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });
      
      // Create offer
      final offer = await _peerConnection!.createOffer(_offerSdpConstraints);
      await _peerConnection!.setLocalDescription(offer);
      
      // Send offer to target
      _sendSignal(targetId, {
        'signal': 'offer',
        'sdp': offer.sdp,
        'type': offer.type,
        'callType': 'audio',
        'callId': _currentCallId,
      });
      
      _setCallState(CallState.ringing);
      AppLogger.i('📞 Audio call started to $targetId (callId: $_currentCallId)', 'WebRTC');
      
      return _currentCallId!;
    } catch (e, stackTrace) {
      _setCallState(CallState.failed);
      AppLogger.e('Failed to start audio call', 'WebRTC', e, stackTrace);
      rethrow;
    }
  }
  
  /// ✅ ОБНОВЛЕНО: Start video call with proper state management
  Future<String> startVideoCall(String targetId) async {
    try {
      if (_currentCallState != CallState.idle) {
        throw Exception('Cannot start call: already in call');
      }
      
      _setCallState(CallState.initiating);
      _currentCallTargetId = targetId;
      _currentCallId = _generateCallId();
      _answerHandled = false;  // ✅ Сбрасываем флаг для нового звонка
      
      // ✅ НОВОЕ: Start call timeout
      _startCallTimeout();
      
      // Create local stream (audio + video)
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 1280, 'max': 1920},
          'height': {'ideal': 720, 'max': 1080},
          'frameRate': {'ideal': 30, 'max': 60},
        },
      });
      
      // Create peer connection
      await _createPeerConnection();
      
      // Add local stream to peer connection
      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });
      
      // Create offer
      final offer = await _peerConnection!.createOffer(_offerSdpConstraints);
      await _peerConnection!.setLocalDescription(offer);
      
      // Send offer to target
      _sendSignal(targetId, {
        'signal': 'offer',
        'sdp': offer.sdp,
        'type': offer.type,
        'callType': 'video',
        'callId': _currentCallId,
      });
      
      _setCallState(CallState.ringing);
      AppLogger.i('📹 Video call started to $targetId (callId: $_currentCallId)', 'WebRTC');
      
      return _currentCallId!;
    } catch (e, stackTrace) {
      _setCallState(CallState.failed);
      AppLogger.e('Failed to start video call', 'WebRTC', e, stackTrace);
      rethrow;
    }
  }
  
  /// ✅ НОВОЕ: Accept incoming call
  Future<void> acceptCall(String callId, String callerId, bool isVideo) async {
    try {
      _currentCallId = callId;
      _currentCallTargetId = callerId;
      _setCallState(CallState.connecting);
      
      // Cancel timeout
      _callTimeoutTimer?.cancel();
      
      AppLogger.i('📞 Accepting ${isVideo ? 'video' : 'audio'} call from $callerId', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to accept call', 'WebRTC', e, stackTrace);
      rethrow;
    }
  }
  
  /// ✅ НОВОЕ: Reject incoming call
  Future<void> rejectCall(String callId, String callerId) async {
    try {
      _sendSignal(callerId, {
        'signal': 'reject',
        'callId': callId,
        'reason': 'rejected',
      });
      
      _resetCallState();
      AppLogger.i('📞 Rejected call from $callerId', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to reject call', 'WebRTC', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Send busy signal
  Future<void> sendBusy(String callId, String callerId) async {
    try {
      _sendSignal(callerId, {
        'signal': 'busy',
        'callId': callId,
      });
      
      AppLogger.i('📞 Sent busy signal to $callerId', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to send busy signal', 'WebRTC', e, stackTrace);
    }
  }
  
  /// Handle incoming offer
  Future<void> handleOffer(Map<String, dynamic> offer) async {
    try {
      // ✅ Определяем тип звонка: сначала из callType, потом по SDP
      bool isVideo = false;
      
      if (offer.containsKey('callType')) {
        isVideo = offer['callType'] == 'video';
        AppLogger.d('✅ Call type from offer: ${offer['callType']}', 'WebRTC');
      } else {
        // Fallback: определяем по SDP
        final sdp = offer['sdp'] as String;
        isVideo = sdp.contains('m=video');
        AppLogger.d('📊 Call type from SDP: ${isVideo ? 'video' : 'audio'}', 'WebRTC');
      }
      
      // ✅ Создаем локальный поток с правильными параметрами
      if (_localStream == null) {
        _localStream = await navigator.mediaDevices.getUserMedia({
          'audio': true,
          'video': isVideo ? {
            'facingMode': 'user',
            'width': {'ideal': 1280},
            'height': {'ideal': 720},
          } : false,
        });
        AppLogger.i('✅ Local stream created for ${isVideo ? 'VIDEO' : 'AUDIO'} call', 'WebRTC');
      }
      
      // Create peer connection if not exists
      if (_peerConnection == null) {
        await _createPeerConnection();
      }
      
      // Add local stream to peer connection
      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });
      
      // Set remote description
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(offer['sdp'], offer['type'] ?? 'offer'),
      );
      
      // Create answer
      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);
      
      // ✅ Send answer back with call type
      _sendSignal(_currentCallTargetId!, {
        'signal': 'answer',
        'sdp': answer.sdp,
        'type': answer.type,
        'callType': isVideo ? 'video' : 'audio',  // ✅ Передаем тип звонка в ответе
      });
      
      AppLogger.i('✅ Handled offer and sent answer for ${isVideo ? 'VIDEO' : 'AUDIO'} call', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to handle offer', 'WebRTC', e, stackTrace);
      rethrow;
    }
  }
  
  // ✅ Флаг для предотвращения повторной обработки answer
  bool _answerHandled = false;
  
  /// Handle incoming answer
  Future<void> handleAnswer(Map<String, dynamic> answer) async {
    try {
      if (_peerConnection == null) {
        AppLogger.w('No peer connection to handle answer', 'WebRTC');
        return;
      }
      
      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Проверяем состояние signaling
      final signalingState = _peerConnection!.signalingState;
      
      // Если уже в stable состоянии - answer уже был обработан
      if (signalingState == RTCSignalingState.RTCSignalingStateStable) {
        AppLogger.w('⚠️ Ignoring duplicate answer - already in stable state', 'WebRTC');
        return;
      }
      
      // Проверяем что мы в состоянии ожидания answer (have-local-offer)
      if (signalingState != RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
        AppLogger.w('⚠️ Cannot set answer in state: $signalingState', 'WebRTC');
        return;
      }
      
      // ✅ Защита от повторной обработки
      if (_answerHandled) {
        AppLogger.w('⚠️ Answer already handled, ignoring duplicate', 'WebRTC');
        return;
      }
      _answerHandled = true;
      
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(answer['sdp'], answer['type'] ?? 'answer'),
      );
      
      AppLogger.i('✅ Handled answer successfully', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to handle answer', 'WebRTC', e, stackTrace);
      // Сбрасываем флаг при ошибке чтобы можно было повторить
      _answerHandled = false;
      rethrow;
    }
  }
  
  /// Handle ICE candidate
  Future<void> handleIceCandidate(Map<String, dynamic> candidate) async {
    try {
      if (_peerConnection == null) {
        AppLogger.w('No peer connection to handle ICE candidate', 'WebRTC');
        return;
      }
      
      await _peerConnection!.addCandidate(
        RTCIceCandidate(
          candidate['candidate'],
          candidate['sdpMid'],
          candidate['sdpMLineIndex'],
        ),
      );
      
      AppLogger.d('Added ICE candidate', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to handle ICE candidate', 'WebRTC', e, stackTrace);
    }
  }
  
  /// ✅ ОБНОВЛЕНО: End call with reason
  Future<void> endCall({CallEndReason reason = CallEndReason.normal}) async {
    try {
      // Flush any pending ICE candidates before ending
      _flushIceCandidates();
      
      // Stop quality stats collection
      _statsTimer?.cancel();
      _statsTimer = null;
      
      // Send end signal with reason
      if (_currentCallTargetId != null) {
        _sendSignal(_currentCallTargetId!, {
          'signal': 'end',
          'callId': _currentCallId,
          'reason': reason.name,
          'duration': callDuration?.inSeconds,
        });
      }
      
      // Close peer connection
      if (_peerConnection != null) {
        await _peerConnection!.close();
        _peerConnection = null;
      }
      
      // Reset ICE state
      _iceGatheringComplete = false;
      _iceCandidatesBuffer.clear();
      _iceBatchTimer?.cancel();
      
      // Stop local stream
      if (_localStream != null) {
        _localStream!.getTracks().forEach((track) => track.stop());
        await _localStream!.dispose();
        _localStream = null;
      }
      
      // Stop remote stream
      if (_remoteStream != null) {
        _remoteStream!.getTracks().forEach((track) => track.stop());
        await _remoteStream!.dispose();
        _remoteStream = null;
      }
      
      _resetCallState();
      
      AppLogger.i('📞 Call ended (reason: ${reason.name})', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to end call', 'WebRTC', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Reset call state
  void _resetCallState() {
    _currentCallTargetId = null;
    _currentCallId = null;
    _callStartTime = null;
    _reconnectAttempts = 0;
    _answerHandled = false;  // ✅ Сбрасываем флаг answer
    _callTimeoutTimer?.cancel();
    _reconnectTimer?.cancel();
    _setCallState(CallState.idle);
  }
  
  /// ✅ НОВОЕ: Generate unique call ID
  String _generateCallId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecond;
    final data = '$timestamp-$random-${_currentCallTargetId ?? 'unknown'}';
    return sha256.convert(utf8.encode(data)).toString().substring(0, 16);
  }
  
  /// ✅ НОВОЕ: Start call timeout
  void _startCallTimeout() {
    _callTimeoutTimer?.cancel();
    _callTimeoutTimer = Timer(_callTimeout, () {
      if (_currentCallState == CallState.ringing ||
          _currentCallState == CallState.initiating) {
        AppLogger.w('📞 Call timeout - no answer', 'WebRTC');
        endCall(reason: CallEndReason.timeout);
      }
    });
  }
  
  /// ✅ НОВОЕ: Start collecting quality stats
  void _startQualityStatsCollection() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      await _collectQualityStats();
    });
  }
  
  /// ✅ НОВОЕ: Collect quality stats from peer connection
  Future<void> _collectQualityStats() async {
    if (_peerConnection == null) return;
    
    try {
      final stats = await _peerConnection!.getStats();
      
      double? packetLoss;
      int? jitter;
      int? rtt;
      int? bitrate;
      String? codec;
      
      for (final report in stats) {
        final values = report.values;
        
        if (report.type == 'inbound-rtp') {
          // Безопасное приведение типов с проверкой
          final packetsLostValue = values['packetsLost'];
          if (packetsLostValue != null) {
            if (packetsLostValue is num) {
              packetLoss = packetsLostValue.toDouble();
            } else if (packetsLostValue is String) {
              packetLoss = double.tryParse(packetsLostValue);
            }
          }
          
          final jitterValue = values['jitter'];
          if (jitterValue != null) {
            if (jitterValue is num) {
              jitter = jitterValue.toInt();
            } else if (jitterValue is String) {
              jitter = int.tryParse(jitterValue);
            }
          }
          
          final codecValue = values['codecId'];
          if (codecValue != null) {
            codec = codecValue.toString();
          }
        }
        
        if (report.type == 'candidate-pair' && values['state'] == 'succeeded') {
          // Безопасное приведение типов с проверкой
          final rttValue = values['currentRoundTripTime'];
          if (rttValue != null) {
            if (rttValue is num) {
              rtt = rttValue.toInt();
            } else if (rttValue is String) {
              rtt = int.tryParse(rttValue);
            }
          }
          
          final bitrateValue = values['availableOutgoingBitrate'];
          if (bitrateValue != null) {
            if (bitrateValue is num) {
              bitrate = bitrateValue.toInt();
            } else if (bitrateValue is String) {
              bitrate = int.tryParse(bitrateValue);
            }
          }
        }
      }
      
      final qualityStats = CallQualityStats(
        packetLoss: packetLoss,
        jitter: jitter,
        roundTripTime: rtt,
        bitrate: bitrate,
        codec: codec,
        timestamp: DateTime.now(),
      );
      
      _qualityStatsController.add(qualityStats);
    } catch (e) {
      AppLogger.w('Failed to collect quality stats: $e', 'WebRTC');
    }
  }
  
  /// Toggle microphone
  void toggleMicrophone(bool enabled) {
    if (_localStream != null) {
      _localStream!.getAudioTracks().forEach((track) {
        track.enabled = enabled;
      });
      AppLogger.i('Microphone ${enabled ? 'enabled' : 'disabled'}', 'WebRTC');
    }
  }
  
  /// Toggle camera
  void toggleCamera(bool enabled) {
    if (_localStream != null) {
      _localStream!.getVideoTracks().forEach((track) {
        track.enabled = enabled;
      });
      AppLogger.i('Camera ${enabled ? 'enabled' : 'disabled'}', 'WebRTC');
    }
  }
  
  /// Switch camera (front/back)
  Future<void> switchCamera() async {
    if (_localStream != null) {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        await Helper.switchCamera(videoTracks.first);
        AppLogger.i('Camera switched', 'WebRTC');
      }
    }
  }
  
  /// Get local stream
  MediaStream? getLocalStream() => _localStream;
  
  /// Get remote stream
  MediaStream? getRemoteStream() => _remoteStream;
  
  /// Get API client for future features
  ApiService? get apiClient => _apiClient;
  
  /// Get storage service for future features
  StorageServiceExtended? get storageService => _storageService;
  
  /// ✅ НОВОЕ: Очистить кеш ICE серверов для принудительного обновления
  void clearIceServersCache() {
    _cachedIceServers = null;
    _iceServersCacheTime = null;
    AppLogger.i('🧊 ICE servers cache cleared', 'WebRTC');
  }
  
  /// ✅ ОБНОВЛЕНО: Create peer connection with enhanced handlers
  Future<void> _createPeerConnection() async {
    final config = await _configuration;
    _peerConnection = await createPeerConnection(config);
    
    // Handle ICE candidates with batching
    _peerConnection!.onIceCandidate = (candidate) {
      if (_currentCallTargetId != null && candidate.candidate != null) {
        _addIceCandidate({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      }
    };
    
    // Handle ICE gathering state changes
    _peerConnection!.onIceGatheringState = (state) {
      AppLogger.d('🧊 ICE gathering state: $state', 'WebRTC');
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete) {
        _iceGatheringComplete = true;
        _flushIceCandidates();
      }
    };
    
    // ✅ ОБНОВЛЕНО: Handle ICE connection state for reconnection
    _peerConnection!.onIceConnectionState = (state) {
      AppLogger.i('🧊 ICE connection state: $state', 'WebRTC');
      
      switch (state) {
        case RTCIceConnectionState.RTCIceConnectionStateConnected:
        case RTCIceConnectionState.RTCIceConnectionStateCompleted:
          _callTimeoutTimer?.cancel();
          _reconnectAttempts = 0;
          if (_currentCallState != CallState.connected) {
            _callStartTime = DateTime.now();
            _setCallState(CallState.connected);
            _startQualityStatsCollection();
          }
          break;
          
        case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
          _setCallState(CallState.reconnecting);
          _attemptReconnect();
          break;
          
        case RTCIceConnectionState.RTCIceConnectionStateFailed:
          if (_reconnectAttempts < _maxReconnectAttempts) {
            _attemptReconnect();
          } else {
            endCall(reason: CallEndReason.networkError);
          }
          break;
          
        case RTCIceConnectionState.RTCIceConnectionStateClosed:
          if (_currentCallState != CallState.idle) {
            _setCallState(CallState.ended);
          }
          break;
          
        default:
          break;
      }
    };
    
    // Handle remote stream (deprecated but still used)
    _peerConnection!.onAddStream = (stream) {
      _remoteStream = stream;
      _remoteStreamController.add(stream);
      AppLogger.i('📺 Remote stream added', 'WebRTC');
    };
    
    // ✅ НОВОЕ: Handle track events (modern API)
    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
        _remoteStreamController.add(_remoteStream!);
        AppLogger.i('📺 Remote track added: ${event.track.kind}', 'WebRTC');
      }
    };
    
    // Handle connection state changes
    _peerConnection!.onConnectionState = (state) {
      AppLogger.i('🔗 Connection state: $state', 'WebRTC');
      
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        if (_reconnectAttempts < _maxReconnectAttempts) {
          _attemptReconnect();
        } else {
          endCall(reason: CallEndReason.networkError);
        }
      }
    };
    
    // ✅ НОВОЕ: Handle signaling state
    _peerConnection!.onSignalingState = (state) {
      AppLogger.d('📡 Signaling state: $state', 'WebRTC');
    };
    
    AppLogger.i('✅ Peer connection created with TURN support', 'WebRTC');
  }
  
  /// ✅ НОВОЕ: Attempt to reconnect
  Future<void> _attemptReconnect() async {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      AppLogger.e('Max reconnect attempts reached', 'WebRTC');
      endCall(reason: CallEndReason.networkError);
      return;
    }
    
    _reconnectAttempts++;
    _setCallState(CallState.reconnecting);
    
    AppLogger.i('🔄 Attempting reconnect $_reconnectAttempts/$_maxReconnectAttempts', 'WebRTC');
    
    // Wait before reconnecting
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: _reconnectAttempts * 2), () async {
      try {
        // Restart ICE
        if (_peerConnection != null) {
          await _peerConnection!.restartIce();
          AppLogger.i('🧊 ICE restarted', 'WebRTC');
        }
      } catch (e) {
        AppLogger.e('Failed to restart ICE: $e', 'WebRTC');
      }
    });
  }
  
  /// Add ICE candidate to buffer
  void _addIceCandidate(Map<String, dynamic> candidate) {
    _iceCandidatesBuffer.add(candidate);
    
    // Если gathering завершен, отправляем сразу
    if (_iceGatheringComplete) {
      _flushIceCandidates();
      return;
    }
    
    // Иначе отправляем батчами каждые 500мс
    _iceBatchTimer?.cancel();
    _iceBatchTimer = Timer(const Duration(milliseconds: 500), () {
      _flushIceCandidates();
    });
  }
  
  /// Flush ICE candidates buffer
  void _flushIceCandidates() {
    if (_iceCandidatesBuffer.isEmpty || _currentCallTargetId == null) return;
    
    AppLogger.i('📦 Sending ${_iceCandidatesBuffer.length} ICE candidates in batch', 'WebRTC');
    
    _sendSignal(_currentCallTargetId!, {
      'signal': 'candidates_batch',
      'candidates': List.from(_iceCandidatesBuffer),
    });
    
    _iceCandidatesBuffer.clear();
    _iceBatchTimer?.cancel();
    _iceBatchTimer = null;
  }
  
  /// Send WebRTC signal
  void _sendSignal(String targetId, Map<String, dynamic> payload) {
    _socketService?.emit('call_signal', {
      'to': targetId,
      'payload': payload,
    });
    AppLogger.d('📤 Sent signal: ${payload['signal']}', 'WebRTC');
  }
  
  /// ✅ НОВОЕ: Get call history from server
  Future<List<Map<String, dynamic>>> getCallHistory({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final completer = Completer<List<Map<String, dynamic>>>();
      
      // Send request
      _socketService?.emit('get_call_history', {
        'limit': limit,
        'offset': offset,
      });
      
      // Wait with timeout
      return await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          return [];
        },
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get call history', 'WebRTC', e, stackTrace);
      return [];
    }
  }
  
  /// Dispose service
  void dispose() {
    _iceBatchTimer?.cancel();
    _iceCandidatesBuffer.clear();
    _statsTimer?.cancel();
    _callTimeoutTimer?.cancel();
    _reconnectTimer?.cancel();
    
    // ✅ Очищаем кеш ICE серверов
    _cachedIceServers = null;
    _iceServersCacheTime = null;
    
    endCall();
    _remoteStreamController.close();
    _callStateController.close();
    _qualityStatsController.close();
    AppLogger.i('WebRTC service disposed', 'WebRTC');
  }
}
