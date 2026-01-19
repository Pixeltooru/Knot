/// 📎 Сервис для выбора и управления файлами
/// 
/// Поддерживает:
/// - 📷 Выбор фото из галереи
/// - 🎥 Выбор видео из галереи
/// - 📄 Выбор файлов
library;

import 'dart:ui' as ui;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../models/message_attachment.dart';
import '../../core/utils/logger.dart';

class FilePickerService {
  static const String _tag = 'FilePicker';
  
  final ImagePicker _imagePicker = ImagePicker();
  
  /// Максимальные размеры файлов
  static const int maxPhotoSize = 50 * 1024 * 1024;  // 50 MB
  static const int maxVideoSize = 500 * 1024 * 1024;  // 500 MB
  static const int maxFileSize = 100 * 1024 * 1024;  // 100 MB

  /// Выбрать фото из галереи
  Future<MessageAttachment?> pickPhoto() async {
    try {
      AppLogger.d('📷 Opening photo picker...', _tag);
      
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,  // Сжимаем до 85% качества
      );

      if (image == null) {
        AppLogger.d('📷 Photo picker cancelled', _tag);
        return null;
      }

      // Проверяем размер
      final file = await image.readAsBytes();
      if (file.length > maxPhotoSize) {
        AppLogger.w('⚠️ Photo too large: ${file.length / (1024 * 1024)} MB (max: ${maxPhotoSize / (1024 * 1024)} MB)', _tag);
        throw Exception('Photo too large');
      }

      // Получаем размеры (если возможно)
      int? width;
      int? height;
      try {
        final codec = await ui.instantiateImageCodec(file);
        final frameInfo = await codec.getNextFrame();
        width = frameInfo.image.width;
        height = frameInfo.image.height;
        frameInfo.image.dispose();
      } catch (e) {
        AppLogger.w('⚠️ Could not decode image dimensions: $e', _tag);
      }

      final attachment = MessageAttachment(
        fileId: 'file_${DateTime.now().millisecondsSinceEpoch}',
        fileName: image.name,
        fileSize: file.length,
        mimeType: _getMimeType(image.name),
        attachmentType: 'image',
        localPath: image.path,
        width: width,
        height: height,
      );

      AppLogger.i('📷 Photo selected: ${image.name} (${attachment.formattedSize})', _tag);
      return attachment;
    } catch (e) {
      AppLogger.e('❌ Failed to pick photo', _tag, e);
      rethrow;
    }
  }

  /// Выбрать видео из галереи
  Future<MessageAttachment?> pickVideo() async {
    try {
      AppLogger.d('🎥 Opening video picker...', _tag);
      
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video == null) {
        AppLogger.d('🎥 Video picker cancelled', _tag);
        return null;
      }

      // Проверяем размер
      final file = await video.readAsBytes();
      if (file.length > maxVideoSize) {
        AppLogger.w('⚠️ Video too large: ${file.length / (1024 * 1024)} MB (max: ${maxVideoSize / (1024 * 1024)} MB)', _tag);
        throw Exception('Video too large');
      }

      final attachment = MessageAttachment(
        fileId: 'file_${DateTime.now().millisecondsSinceEpoch}',
        fileName: video.name,
        fileSize: file.length,
        mimeType: _getMimeType(video.name),
        attachmentType: 'video',
        localPath: video.path,
      );

      AppLogger.i('🎥 Video selected: ${video.name} (${attachment.formattedSize})', _tag);
      return attachment;
    } catch (e) {
      AppLogger.e('❌ Failed to pick video', _tag, e);
      rethrow;
    }
  }

  /// Выбрать файл
  Future<MessageAttachment?> pickFile() async {
    try {
      AppLogger.d('📄 Opening file picker...', _tag);
      
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        AppLogger.d('📄 File picker cancelled', _tag);
        return null;
      }

      final file = result.files.first;
      final fileSize = file.size;

      // Проверяем размер
      if (fileSize > maxFileSize) {
        AppLogger.w('⚠️ File too large: ${fileSize / (1024 * 1024)} MB (max: ${maxFileSize / (1024 * 1024)} MB)', _tag);
        throw Exception('File too large');
      }

      final attachment = MessageAttachment(
        fileId: 'file_${DateTime.now().millisecondsSinceEpoch}',
        fileName: file.name,
        fileSize: fileSize,
        mimeType: _getMimeType(file.name),
        attachmentType: 'file',
        localPath: file.path,
      );

      AppLogger.i('📄 File selected: ${file.name} (${attachment.formattedSize})', _tag);
      return attachment;
    } catch (e) {
      AppLogger.e('❌ Failed to pick file', _tag, e);
      rethrow;
    }
  }

  /// Выбрать несколько файлов
  Future<List<MessageAttachment>> pickMultipleFiles() async {
    try {
      AppLogger.d('📄 Opening multi-file picker...', _tag);
      
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
      );

      if (result == null || result.files.isEmpty) {
        AppLogger.d('📄 Multi-file picker cancelled', _tag);
        return [];
      }

      final attachments = <MessageAttachment>[];

      for (final file in result.files) {
        final fileSize = file.size;

        // Проверяем размер
        if (fileSize > maxFileSize) {
          AppLogger.w('⚠️ File too large: ${file.name} (${fileSize / (1024 * 1024)} MB)', _tag);
          continue;
        }

        final attachment = MessageAttachment(
          fileId: 'file_${DateTime.now().millisecondsSinceEpoch}_${attachments.length}',
          fileName: file.name,
          fileSize: fileSize,
          mimeType: _getMimeType(file.name),
          attachmentType: 'file',
          localPath: file.path,
        );

        attachments.add(attachment);
      }

      AppLogger.i('📄 Selected ${attachments.length} files', _tag);
      return attachments;
    } catch (e) {
      AppLogger.e('❌ Failed to pick multiple files', _tag, e);
      rethrow;
    }
  }

  /// Выбрать фото или видео
  Future<MessageAttachment?> pickImageOrVideo() async {
    try {
      AppLogger.d('📷🎥 Opening image/video picker...', _tag);
      
      final XFile? media = await _imagePicker.pickMedia();

      if (media == null) {
        AppLogger.d('📷🎥 Media picker cancelled', _tag);
        return null;
      }

      final file = await media.readAsBytes();
      final mimeType = _getMimeType(media.name);
      final attachmentType = mimeType.startsWith('video/') ? 'video' : 'image';

      // Проверяем размер
      final maxSize = attachmentType == 'video' ? maxVideoSize : maxPhotoSize;
      if (file.length > maxSize) {
        AppLogger.w('⚠️ Media too large: ${file.length / (1024 * 1024)} MB', _tag);
        throw Exception('Media too large');
      }

      final attachment = MessageAttachment(
        fileId: 'file_${DateTime.now().millisecondsSinceEpoch}',
        fileName: media.name,
        fileSize: file.length,
        mimeType: mimeType,
        attachmentType: attachmentType,
        localPath: media.path,
      );

      AppLogger.i('📷🎥 Media selected: ${media.name} ($attachmentType)', _tag);
      return attachment;
    } catch (e) {
      AppLogger.e('❌ Failed to pick media', _tag, e);
      rethrow;
    }
  }

  /// Получить MIME тип по расширению файла
  String _getMimeType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    
    const mimeTypes = {
      // Фото
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'bmp': 'image/bmp',
      'svg': 'image/svg+xml',
      'tiff': 'image/tiff',
      
      // Видео
      'mp4': 'video/mp4',
      'webm': 'video/webm',
      'mov': 'video/quicktime',
      'avi': 'video/x-msvideo',
      'mkv': 'video/x-matroska',
      'flv': 'video/x-flv',
      'wmv': 'video/x-ms-wmv',
      
      // Документы
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain',
      'csv': 'text/csv',
      'json': 'application/json',
      'xml': 'application/xml',
      
      // Архивы
      'zip': 'application/zip',
      'rar': 'application/x-rar-compressed',
      '7z': 'application/x-7z-compressed',
      'tar': 'application/x-tar',
      'gz': 'application/gzip',
      
      // Аудио
      'mp3': 'audio/mpeg',
      'wav': 'audio/wav',
      'flac': 'audio/flac',
      'aac': 'audio/aac',
      'ogg': 'audio/ogg',
      'm4a': 'audio/mp4',
    };
    
    return mimeTypes[extension] ?? 'application/octet-stream';
  }

  /// Проверить, поддерживается ли тип файла
  bool isSupportedMimeType(String mimeType) {
    const supportedTypes = [
      // Фото
      'image/jpeg',
      'image/png',
      'image/gif',
      'image/webp',
      'image/bmp',
      'image/svg+xml',
      'image/tiff',
      
      // Видео
      'video/mp4',
      'video/webm',
      'video/quicktime',
      'video/x-msvideo',
      'video/x-matroska',
      'video/x-flv',
      'video/x-ms-wmv',
      
      // Документы
      'application/pdf',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-excel',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'application/vnd.ms-powerpoint',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'text/plain',
      'text/csv',
      'application/json',
      'application/xml',
      
      // Архивы
      'application/zip',
      'application/x-rar-compressed',
      'application/x-7z-compressed',
      'application/x-tar',
      'application/gzip',
      
      // Аудио
      'audio/mpeg',
      'audio/wav',
      'audio/flac',
      'audio/aac',
      'audio/ogg',
      'audio/mp4',
    ];
    
    return supportedTypes.contains(mimeType);
  }
}
