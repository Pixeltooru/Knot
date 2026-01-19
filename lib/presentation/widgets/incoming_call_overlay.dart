import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/call_provider.dart';
import '../screens/call/webrtc_call_screen.dart';
import '../../core/utils/logger.dart';

/// Оверлей входящего вызова
class IncomingCallOverlay extends ConsumerStatefulWidget {
  const IncomingCallOverlay({super.key});

  @override
  ConsumerState<IncomingCallOverlay> createState() => _IncomingCallOverlayState();
}

class _IncomingCallOverlayState extends ConsumerState<IncomingCallOverlay> {
  // ✅ Флаг для предотвращения повторного открытия экрана звонка
  bool _callScreenOpened = false;
  
  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callProvider);
    
    // ✅ Слушаем изменения статуса звонка для автонавигации
    ref.listen<CallState>(callProvider, (previous, next) {
      // ✅ Сбрасываем флаг при завершении звонка
      if (next.status == CallStatus.idle || next.status == CallStatus.ended) {
        _callScreenOpened = false;
        return;
      }
      
      // ✅ Открываем экран звонка при переходе в connecting (после acceptCall)
      if (next.status == CallStatus.connecting && 
          previous?.status == CallStatus.incoming &&
          !_callScreenOpened) {
        _callScreenOpened = true;
        AppLogger.i('🎬 Opening call screen after accepting incoming call', 'IncomingCall');
        
        _openCallScreen(
          context: context,
          callerId: next.callerId!,
          callerName: next.callerId!,
          isVideo: next.isVideoCall,
          isIncoming: true,
        );
      }
      
      // ✅ Открываем экран при исходящем звонке (outgoing -> connecting)
      if (next.status == CallStatus.connecting && 
          previous?.status == CallStatus.outgoing &&
          !_callScreenOpened) {
        _callScreenOpened = true;
        AppLogger.i('🎬 Opening call screen for outgoing call', 'IncomingCall');
        
        _openCallScreen(
          context: context,
          callerId: next.calleeId!,
          callerName: next.calleeId!,
          isVideo: next.isVideoCall,
          isIncoming: false,
        );
      }
      
      // ✅ Также открываем при connected если экран еще не открыт
      if (next.status == CallStatus.connected && !_callScreenOpened) {
        _callScreenOpened = true;
        AppLogger.i('🎬 Opening call screen after connection established', 'IncomingCall');
        
        final callerId = next.callerId ?? next.calleeId;
        if (callerId != null) {
          _openCallScreen(
            context: context,
            callerId: callerId,
            callerName: callerId,
            isVideo: next.isVideoCall,
            isIncoming: next.callerId != null,
          );
        }
      }
    });

    // ✅ Показываем только если есть входящий звонок
    if (callState.status != CallStatus.incoming) {
      return const SizedBox.shrink();
    }

    final callerId = callState.callerId ?? 'Unknown';
    final isVideo = callState.isVideoCall;

    // Wrap в Theme + Directionality для работы вне MaterialApp
    return Theme(
      data: ThemeData.dark(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Material(
          color: Colors.black.withValues(alpha: 0.85),
          child: SafeArea(
            child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Аватар звонящего
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                    blurRadius: 30,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  callerId.isNotEmpty ? callerId[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Имя звонящего
            Text(
              callerId,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // Тип звонка
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isVideo ? Icons.videocam : Icons.call,
                  color: Colors.white70,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  isVideo ? 'Входящий видеозвонок' : 'Входящий звонок',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 18,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 60),

            // Кнопки принять/отклонить
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Кнопка отклонить
                Column(
                  children: [
                    InkWell(
                      onTap: () => _rejectCall(ref),
                      borderRadius: BorderRadius.circular(35),
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.call_end,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Отклонить',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),

                // Кнопка принять
                Column(
                  children: [
                    InkWell(
                      onTap: () => _acceptCall(context, ref),
                      borderRadius: BorderRadius.circular(35),
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.call,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Принять',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// ✅ Открыть экран звонка
  void _openCallScreen({
    required BuildContext context,
    required String callerId,
    required String callerName,
    required bool isVideo,
    required bool isIncoming,
  }) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => WebRTCCallScreen(
          callerId: callerId,
          callerName: callerName,
          isVideo: isVideo,
          isIncoming: isIncoming,
        ),
      ),
    );
  }

  /// Принять звонок
  void _acceptCall(BuildContext context, WidgetRef ref) {
    AppLogger.i('✅ User accepted call', 'IncomingCall');
    ref.read(callProvider.notifier).acceptCall();
  }

  /// Отклонить звонок
  void _rejectCall(WidgetRef ref) {
    AppLogger.i('❌ User rejected call', 'IncomingCall');
    ref.read(callProvider.notifier).rejectCall();
  }
}
