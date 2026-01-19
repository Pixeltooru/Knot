// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_media.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$FeedMediaImpl _$$FeedMediaImplFromJson(Map<String, dynamic> json) =>
    _$FeedMediaImpl(
      mediaId: json['mediaId'] as String,
      fileName: json['fileName'] as String,
      fileSize: (json['fileSize'] as num).toInt(),
      mimeType: json['mimeType'] as String,
      mediaType: json['mediaType'] as String,
      fileUrl: json['fileUrl'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      durationMs: (json['durationMs'] as num?)?.toInt(),
      isEncrypted: json['isEncrypted'] as bool? ?? true,
    );

Map<String, dynamic> _$$FeedMediaImplToJson(_$FeedMediaImpl instance) =>
    <String, dynamic>{
      'mediaId': instance.mediaId,
      'fileName': instance.fileName,
      'fileSize': instance.fileSize,
      'mimeType': instance.mimeType,
      'mediaType': instance.mediaType,
      'fileUrl': instance.fileUrl,
      'thumbnailUrl': instance.thumbnailUrl,
      'width': instance.width,
      'height': instance.height,
      'durationMs': instance.durationMs,
      'isEncrypted': instance.isEncrypted,
    };
