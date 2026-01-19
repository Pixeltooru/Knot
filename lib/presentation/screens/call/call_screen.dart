import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../domain/services/webrtc_service.dart';
import '../../../domain/services/storage_service.dart';
import '../../../data/remote/api_service.dart';
import '../../../config.dart';
import '../../../core/utils/logger.dart';
import '../../../core/socket/mhp2_socket_service.dart';
// Websocket provider removed
import '../../widgets/cached_avatar_image.dart';

/// Экран видео/аудио звонка
class CallScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String chatName;
  final bool isVideo;

  const CallScreen({
    super.key,
    required this.chatId,
    required this.chatName,
    this.isVideo = true,
  });

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  final _webrtcService = WebRTCService();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isFrontCamera = true;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _initializeCall();
  }

  Future<void> _initializeCall() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();

      // MHP2SocketService для WebRTC
      final socketService = MHP2SocketService.instance;
      
      // Создаем временные экземпляры сервисов для WebRTC
      // В реальном приложении лучше использовать DI через провайдеры
      final storageService = StorageServiceExtended();
      final token = await storageService.getAuthToken();
      
      final dio = Dio(BaseOptions(
        baseUrl: AppConfig.httpBase,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ));
      
      // Добавляем токен если есть
      if (token != null) {
        dio.options.headers['Authorization'] = 'Bearer $token';
      }
      
      final apiService = ApiService(dio);

      await _webrtcService.initialize(
        socketService: socketService,
        apiClient: apiService,
        storageService: storageService,
      );

      // Запускаем звонок
      if (widget.isVideo) {
        await _webrtcService.startVideoCall(widget.chatId);
      } else {
        await _webrtcService.startAudioCall(widget.chatId);
      }

      // Устанавливаем локальный поток
      final localStream = _webrtcService.getLocalStream();
      if (localStream != null) {
        _localRenderer.srcObject = localStream;
      }

      // Слушаем удаленный поток
      _webrtcService.remoteStream.listen((stream) {
        setState(() {
          _remoteRenderer.srcObject = stream;
          _isConnected = true;
        });
      });
    } catch (e) {
      AppLogger.e('Failed to initialize call', 'CallScreen', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
        context.pop();
      }
    }
  }

  Future<void> _toggleMute() async {
    setState(() {
      _isMuted = !_isMuted;
      _webrtcService.toggleMicrophone(!_isMuted);
    });
  }

  Future<void> _toggleCamera() async {
    setState(() {
      _isCameraOff = !_isCameraOff;
      _webrtcService.toggleCamera(!_isCameraOff);
    });
  }

  Future<void> _switchCamera() async {
    try {
      await _webrtcService.switchCamera();
      setState(() {
        _isFrontCamera = !_isFrontCamera;
      });
    } catch (e) {
      AppLogger.e('Failed to switch camera', 'CallScreen', e);
    }
  }

  Future<void> _endCall() async {
    await _webrtcService.endCall();
    if (mounted) {
      if (context.mounted) {
        if (context.mounted) {
          context.pop();
        }
      }
    }
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Удаленное видео (на весь экран)
          if (widget.isVideo && _isConnected)
            Positioned.fill(
              child: RTCVideoView(_remoteRenderer, mirror: false),
            )
          else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CachedAvatarImage(
                    userId: widget.chatId,
                    displayName: widget.chatName,
                    radius: 60,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.chatName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isConnected ? 'Подключено' : 'Звонок...',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

          // Локальное видео (маленькое окно сверху справа)
          if (widget.isVideo && !_isCameraOff)
            Positioned(
              top: 50,
              right: 16,
              child: Container(
                width: 120,
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                clipBehavior: Clip.hardEdge,
                child: RTCVideoView(_localRenderer, mirror: true),
              ),
            ),

          // Верхняя панель с названием и кнопкой закрытия
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.chatName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    IconButton(
                      onPressed: _endCall,
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Нижняя панель с кнопками управления
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Микрофон
                    _buildControlButton(
                      icon: _isMuted ? Icons.mic_off : Icons.mic,
                      label: _isMuted ? 'Выкл' : 'Вкл',
                      onPressed: _toggleMute,
                      color: _isMuted ? Colors.red : Colors.white,
                    ),

                    // Камера (только для видеозвонка)
                    if (widget.isVideo)
                      _buildControlButton(
                        icon: _isCameraOff ? Icons.videocam_off : Icons.videocam,
                        label: _isCameraOff ? 'Выкл' : 'Вкл',
                        onPressed: _toggleCamera,
                        color: _isCameraOff ? Colors.red : Colors.white,
                      ),

                    // Переключить камеру (только для видеозвонка)
                    if (widget.isVideo)
                      _buildControlButton(
                        icon: Icons.flip_camera_android,
                        label: 'Камера',
                        onPressed: _switchCamera,
                      ),

                    // Завершить звонок
                    _buildControlButton(
                      icon: Icons.call_end,
                      label: 'Завершить',
                      onPressed: _endCall,
                      color: Colors.red,
                      backgroundColor: Colors.red,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color color = Colors.white,
    Color? backgroundColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: backgroundColor ?? Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: color, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
