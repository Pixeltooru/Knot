import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../providers/call_provider.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/cached_avatar_image.dart';

/// Экран WebRTC звонка с E2E шифрованием (в разработке)
class WebRTCCallScreen extends ConsumerStatefulWidget {
  final String callerId;
  final String callerName;
  final bool isIncoming;
  final bool isVideo;
  
  const WebRTCCallScreen({
    super.key,
    required this.callerId,
    required this.callerName,
    required this.isIncoming,
    this.isVideo = false,
  });

  @override
  ConsumerState<WebRTCCallScreen> createState() => _WebRTCCallScreenState();
}

class _WebRTCCallScreenState extends ConsumerState<WebRTCCallScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  Timer? _callTimer;
  Duration _callDuration = Duration.zero;
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  bool _isVideoOff = false;
  
  @override
  void initState() {
    super.initState();
    _initializeRenderers();
    _startCallTimer();
  }
  
  Future<void> _initializeRenderers() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();
      
      // ✅ Получаем начальные потоки
      final callState = ref.read(callProvider);
      if (callState.localStream != null) {
        _localRenderer.srcObject = callState.localStream;
      }
      if (callState.remoteStream != null) {
        _remoteRenderer.srcObject = callState.remoteStream;
      }
      
      AppLogger.i('📹 WebRTC renderers initialized', 'Call');
    } catch (e) {
      AppLogger.e('Failed to initialize renderers', 'Call', e);
    }
  }
  
  void _startCallTimer() {
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _callDuration = Duration(seconds: _callDuration.inSeconds + 1);
        });
      }
    });
  }
  
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }
  
  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    ref.read(callProvider.notifier).toggleMute();
    AppLogger.d('🎤 Mute toggled: $_isMuted', 'Call');
  }
  
  void _toggleSpeaker() {
    setState(() => _isSpeakerOn = !_isSpeakerOn);
    ref.read(callProvider.notifier).toggleSpeaker();
    AppLogger.d('🔊 Speaker toggled: $_isSpeakerOn', 'Call');
  }
  
  void _toggleVideo() {
    if (widget.isVideo) {
      setState(() => _isVideoOff = !_isVideoOff);
      ref.read(callProvider.notifier).toggleVideo();
      AppLogger.d('📹 Video toggled: ${!_isVideoOff}', 'Call');
    }
  }
  
  void _endCall() {
    AppLogger.i('📞 Ending call', 'Call');
    ref.read(callProvider.notifier).endCall();
    Navigator.of(context).pop();
  }
  
  @override
  void dispose() {
    _callTimer?.cancel();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callProvider);
    
    // ✅ Слушаем изменения потоков и обновляем renderers
    ref.listen<CallState>(callProvider, (previous, next) {
      // Обновляем локальный поток
      if (next.localStream != previous?.localStream && next.localStream != null) {
        _localRenderer.srcObject = next.localStream;
        AppLogger.d('📹 Local stream updated', 'Call');
      }
      
      // Обновляем удаленный поток
      if (next.remoteStream != previous?.remoteStream && next.remoteStream != null) {
        _remoteRenderer.srcObject = next.remoteStream;
        AppLogger.d('📹 Remote stream updated', 'Call');
      }
      
      // ✅ Закрываем экран при завершении звонка
      if (next.status == CallStatus.ended || next.status == CallStatus.idle) {
        AppLogger.i('📞 Call ended, closing screen', 'Call');
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    });
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Remote video or avatar
          if (widget.isVideo && !_isVideoOff && callState.remoteStream != null)
            Positioned.fill(
              child: RTCVideoView(
                _remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.blue.shade900, Colors.black],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CachedAvatarImage(
                      userId: widget.callerId,
                      displayName: widget.callerName,
                      radius: 80,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      widget.callerName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(_callDuration),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      callState.status.toString().split('.').last,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          
          // Local video (picture-in-picture)
          if (widget.isVideo && !_isVideoOff && callState.localStream != null)
            Positioned(
              top: 50,
              right: 20,
              width: 120,
              height: 160,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: RTCVideoView(
                    _localRenderer,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),
            ),
          
          // Call controls
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Mute button
                _CallButton(
                  icon: _isMuted ? Icons.mic_off : Icons.mic,
                  backgroundColor: _isMuted ? Colors.red : Colors.grey.shade800,
                  onPressed: _toggleMute,
                  label: _isMuted ? 'Unmute' : 'Mute',
                ),
                
                // Speaker button
                _CallButton(
                  icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_down,
                  backgroundColor: Colors.grey.shade800,
                  onPressed: _toggleSpeaker,
                  label: 'Speaker',
                ),
                
                // Video toggle (if video call)
                if (widget.isVideo)
                  _CallButton(
                    icon: _isVideoOff ? Icons.videocam_off : Icons.videocam,
                    backgroundColor: _isVideoOff ? Colors.red : Colors.grey.shade800,
                    onPressed: _toggleVideo,
                    label: 'Video',
                  ),
                
                // End call
                _CallButton(
                  icon: Icons.call_end,
                  backgroundColor: Colors.red,
                  size: 70,
                  onPressed: _endCall,
                  label: 'End',
                ),
              ],
            ),
          ),
          
          // E2E encryption indicator (в разработке)
          Positioned(
            top: 50,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.shade700,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'E2E (Dev)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final VoidCallback onPressed;
  final double size;
  final String label;
  
  const _CallButton({
    required this.icon,
    required this.backgroundColor,
    required this.onPressed,
    this.size = 60,
    this.label = '',
  });
  
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: backgroundColor.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: size * 0.5,
            ),
          ),
        ),
        if (label.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}
