import '../../core/constants/app_constants.dart';
import 'user_model.dart';

/// Модель звонка
class CallModel {
  final String id;
  final String callerId;
  final String recipientId;
  final UserModel? caller;
  final UserModel? recipient;
  final CallType type;
  final CallStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? duration; // в секундах
  final String? endReason;
  final Map<String, dynamic>? metadata;
  
  CallModel({
    required this.id,
    required this.callerId,
    required this.recipientId,
    this.caller,
    this.recipient,
    required this.type,
    this.status = CallStatus.idle,
    required this.startedAt,
    this.endedAt,
    this.duration,
    this.endReason,
    this.metadata,
  });
  
  /// Создание из JSON
  factory CallModel.fromJson(Map<String, dynamic> json) {
    return CallModel(
      id: (json['id'] as String?) ?? '',
      callerId: json['caller_id']?.toString() ?? '',
      recipientId: json['recipient_id']?.toString() ?? '',
      caller: json['caller'] != null 
          ? UserModel.fromJson(json['caller'] as Map<String, dynamic>) 
          : null,
      recipient: json['recipient'] != null 
          ? UserModel.fromJson(json['recipient'] as Map<String, dynamic>) 
          : null,
      type: _parseType(json['type'] as String?),
      status: _parseStatus(json['status'] as String?),
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : DateTime.now(),
      endedAt: json['ended_at'] != null
          ? DateTime.parse(json['ended_at'] as String)
          : null,
      duration: json['duration'] as int?,
      endReason: json['end_reason'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }
  
  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'caller_id': callerId,
      'recipient_id': recipientId,
      'caller': caller?.toJson(),
      'recipient': recipient?.toJson(),
      'type': type.name,
      'status': status.name,
      'started_at': startedAt.toIso8601String(),
      'ended_at': endedAt?.toIso8601String(),
      'duration': duration,
      'end_reason': endReason,
      'metadata': metadata,
    };
  }
  
  /// Копирование с изменениями
  CallModel copyWith({
    String? id,
    String? callerId,
    String? recipientId,
    UserModel? caller,
    UserModel? recipient,
    CallType? type,
    CallStatus? status,
    DateTime? startedAt,
    DateTime? endedAt,
    int? duration,
    String? endReason,
    Map<String, dynamic>? metadata,
  }) {
    return CallModel(
      id: id ?? this.id,
      callerId: callerId ?? this.callerId,
      recipientId: recipientId ?? this.recipientId,
      caller: caller ?? this.caller,
      recipient: recipient ?? this.recipient,
      type: type ?? this.type,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      duration: duration ?? this.duration,
      endReason: endReason ?? this.endReason,
      metadata: metadata ?? this.metadata,
    );
  }
  
  /// Форматированная длительность
  String get formattedDuration {
    if (duration == null) return '0:00';
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
  
  /// Парсинг типа
  static CallType _parseType(String? type) {
    switch (type?.toLowerCase()) {
      case 'video':
        return CallType.video;
      default:
        return CallType.audio;
    }
  }
  
  /// Парсинг статуса
  static CallStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'ringing':
        return CallStatus.ringing;
      case 'connecting':
        return CallStatus.connecting;
      case 'connected':
        return CallStatus.connected;
      case 'ended':
        return CallStatus.ended;
      case 'failed':
        return CallStatus.failed;
      case 'rejected':
        return CallStatus.rejected;
      case 'missed':
        return CallStatus.missed;
      default:
        return CallStatus.idle;
    }
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CallModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
