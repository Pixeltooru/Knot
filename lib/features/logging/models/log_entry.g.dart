// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$LogEntryImpl _$$LogEntryImplFromJson(Map<String, dynamic> json) =>
    _$LogEntryImpl(
      message: json['message'] as String,
      level: $enumDecode(_$LogLevelEnumMap, json['level']),
      timestamp: DateTime.parse(json['timestamp'] as String),
      tag: json['tag'] as String?,
      stackTrace: json['stackTrace'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$LogEntryImplToJson(_$LogEntryImpl instance) =>
    <String, dynamic>{
      'message': instance.message,
      'level': _$LogLevelEnumMap[instance.level]!,
      'timestamp': instance.timestamp.toIso8601String(),
      'tag': instance.tag,
      'stackTrace': instance.stackTrace,
      'metadata': instance.metadata,
    };

const _$LogLevelEnumMap = {
  LogLevel.debug: 'debug',
  LogLevel.info: 'info',
  LogLevel.warning: 'warning',
  LogLevel.error: 'error',
  LogLevel.critical: 'critical',
};
