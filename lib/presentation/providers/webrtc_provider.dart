import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../domain/services/webrtc_service.dart';
import '../../core/socket/mhp2_socket_service.dart';
import '../../data/remote/api_service.dart';
import '../../domain/services/storage_service.dart';
import '../../core/di/service_locator.dart';
import '../../core/utils/logger.dart';

/// Состояние WebRTC
class WebRTCState {
  final bool isInitialized;
  final bool isInCall;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;
  final String? currentCallTargetId;
  final MediaStream? localStream;
  final MediaStream? remoteStream;
  final String? error;

  WebRTCState({
    this.isInitialized = false,
    this.isInCall = false,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.currentCallTargetId,
    this.localStream,
    this.remoteStream,
    this.error,
  });

  WebRTCState copyWith({
    bool? isInitialized,
    bool? isInCall,
    bool? isMicrophoneEnabled,
    bool? isCameraEnabled,
    String? currentCallTargetId,
    MediaStream? localStream,
    MediaStream? remoteStream,
    String? error,
  }) {
    return WebRTCState(
      isInitialized: isInitialized ?? this.isInitialized,
      isInCall: isInCall ?? this.isInCall,
      isMicrophoneEnabled: isMicrophoneEnabled ?? this.isMicrophoneEnabled,
      isCameraEnabled: isCameraEnabled ?? this.isCameraEnabled,
      currentCallTargetId: currentCallTargetId ?? this.currentCallTargetId,
      localStream: localStream ?? this.localStream,
      remoteStream: remoteStream ?? this.remoteStream,
      error: error,
    );
  }
}

/// Провайдер WebRTC
class WebRTCNotifier extends StateNotifier<WebRTCState> {
  final WebRTCService _webrtcService;
  final MHP2SocketService _socketService;
  final ApiService _apiService;
  final StorageServiceExtended _storageService;

  WebRTCNotifier(
    this._webrtcService,
    this._socketService,
    this._apiService,
    this._storageService,
  ) : super(WebRTCState()) {
    _init();
  }

  Future<void> _init() async {
    try {
      await _webrtcService.initialize(
        socketService: _socketService,
        apiClient: _apiService,
        storageService: _storageService,
      );
      
      // Слушаем remote stream
      _webrtcService.remoteStream.listen((stream) {
        state = state.copyWith(remoteStream: stream);
      });

      state = state.copyWith(isInitialized: true);
      AppLogger.i('WebRTC provider initialized', 'WebRTC');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize WebRTC provider', 'WebRTC', e, stackTrace);
      state = state.copyWith(error: e.toString());
    }
  }

  /// Начать аудио звонок
  Future<void> startAudioCall(String targetId) async {
    try {
      state = state.copyWith(currentCallTargetId: targetId);
      await _webrtcService.startAudioCall(targetId);
      
      final localStream = _webrtcService.getLocalStream();
      state = state.copyWith(
        isInCall: true,
        localStream: localStream,
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to start audio call', 'WebRTC', e, stackTrace);
      state = state.copyWith(error: e.toString());
    }
  }

  /// Начать видео звонок
  Future<void> startVideoCall(String targetId) async {
    try {
      state = state.copyWith(currentCallTargetId: targetId);
      await _webrtcService.startVideoCall(targetId);
      
      final localStream = _webrtcService.getLocalStream();
      state = state.copyWith(
        isInCall: true,
        localStream: localStream,
        isCameraEnabled: true,
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to start video call', 'WebRTC', e, stackTrace);
      state = state.copyWith(error: e.toString());
    }
  }

  /// Завершить звонок
  Future<void> endCall() async {
    try {
      await _webrtcService.endCall();
      state = state.copyWith(
        isInCall: false,
        currentCallTargetId: null,
        localStream: null,
        remoteStream: null,
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to end call', 'WebRTC', e, stackTrace);
    }
  }

  /// Переключить микрофон
  void toggleMicrophone() {
    final enabled = !state.isMicrophoneEnabled;
    _webrtcService.toggleMicrophone(enabled);
    state = state.copyWith(isMicrophoneEnabled: enabled);
  }

  /// Переключить камеру
  void toggleCamera() {
    final enabled = !state.isCameraEnabled;
    _webrtcService.toggleCamera(enabled);
    state = state.copyWith(isCameraEnabled: enabled);
  }

  /// Переключить камеру (фронтальная/задняя)
  Future<void> switchCamera() async {
    try {
      await _webrtcService.switchCamera();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to switch camera', 'WebRTC', e, stackTrace);
    }
  }

  @override
  void dispose() {
    _webrtcService.dispose();
    super.dispose();
  }
}

/// Провайдер WebRTC
final webrtcProvider = StateNotifierProvider<WebRTCNotifier, WebRTCState>((ref) {
  final webrtcService = ref.watch(webrtcServiceProvider);
  final socketService = ref.watch(socketServiceProvider);
  final apiService = ref.watch(apiServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return WebRTCNotifier(webrtcService, socketService, apiService, storageService);
});
