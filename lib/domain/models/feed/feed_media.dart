import 'package:freezed_annotation/freezed_annotation.dart';

part 'feed_media.freezed.dart';
part 'feed_media.g.dart';

@freezed
class FeedMedia with _$FeedMedia {
  const factory FeedMedia({
    required String mediaId,
    required String fileName,
    required int fileSize,
    required String mimeType,
    required String mediaType,
    required String fileUrl,
    String? thumbnailUrl,
    int? width,
    int? height,
    int? durationMs,
    @Default(true) bool isEncrypted,
  }) = _FeedMedia;

  factory FeedMedia.fromJson(Map<String, dynamic> json) =>
      _$FeedMediaFromJson(json);
}
