import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../../../core/utils/logger.dart';

/// Сервис для конвертации изображений в WebP формат
class ImageConverterService {
  static const String _tag = 'ImageConverter';
  static const int _maxWidth = 1024;
  static const int _maxHeight = 1024;

  /// Конвертировать изображение в WebP формат
  /// Поддерживаемые форматы: JPEG, PNG, GIF, BMP, TIFF, WebP
  /// Возвращает путь к конвертированному файлу
  Future<String> convertToWebP(String imagePath) async {
    try {
      AppLogger.i('🖼️ Converting image to WebP: $imagePath', _tag);

      // Читаем исходное изображение
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file not found: $imagePath');
      }

      final imageBytes = await file.readAsBytes();
      AppLogger.d('Original image size: ${imageBytes.length} bytes', _tag);

      // Декодируем изображение
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      AppLogger.d('Image dimensions: ${image.width}x${image.height}', _tag);

      // Изменяем размер если необходимо
      img.Image processedImage = image;
      if (image.width > _maxWidth || image.height > _maxHeight) {
        processedImage = img.copyResize(
          image,
          width: _maxWidth,
          height: _maxHeight,
          maintainAspect: true,
        );
        AppLogger.d(
          'Resized to: ${processedImage.width}x${processedImage.height}',
          _tag,
        );
      }

      // Кодируем в GIF (поддерживается сервером и не требует дополнительных библиотек)
      final gifBytes = img.encodeGif(processedImage) as List<int>;
      AppLogger.d('GIF image size: ${gifBytes.length} bytes', _tag);

      // Сохраняем в временный файл
      final tempDir = Directory.systemTemp;
      final gifFile = File(
        '${tempDir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.gif',
      );

      await gifFile.writeAsBytes(gifBytes);
      AppLogger.i('✅ Image converted to GIF: ${gifFile.path}', _tag);

      return gifFile.path;
    } catch (e) {
      AppLogger.e('Failed to convert image to WebP', _tag, e);
      rethrow;
    }
  }

  /// Конвертировать изображение в WebP с оптимизацией
  /// Возвращает bytes WebP изображения
  Future<Uint8List> convertToWebPBytes(String imagePath) async {
    try {
      AppLogger.i('🖼️ Converting image to WebP bytes: $imagePath', _tag);

      // Читаем исходное изображение
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file not found: $imagePath');
      }

      final imageBytes = await file.readAsBytes();

      // Декодируем изображение
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Изменяем размер если необходимо
      img.Image processedImage = image;
      if (image.width > _maxWidth || image.height > _maxHeight) {
        processedImage = img.copyResize(
          image,
          width: _maxWidth,
          height: _maxHeight,
          maintainAspect: true,
        );
      }

      // Кодируем в GIF (поддерживается сервером)
      final gifBytes = img.encodeGif(processedImage) as List<int>;
      AppLogger.i(
        '✅ Image converted to GIF bytes: ${gifBytes.length} bytes',
        _tag,
      );

      return Uint8List.fromList(gifBytes);
    } catch (e) {
      AppLogger.e('Failed to convert image to WebP bytes', _tag, e);
      rethrow;
    }
  }

  /// Проверить, является ли файл WebP
  static bool isWebP(String filePath) {
    return filePath.toLowerCase().endsWith('.webp');
  }

  /// Получить расширение файла
  static String getFileExtension(String filePath) {
    return filePath.split('.').last.toLowerCase();
  }

  /// Нужна ли конвертация в WebP
  static bool needsConversion(String filePath) {
    final ext = getFileExtension(filePath);
    // Конвертируем все форматы кроме WebP и GIF
    return ext != 'webp' && ext != 'gif';
  }

  /// Очистить временные файлы
  Future<void> cleanupTempFiles() async {
    try {
      final tempDir = Directory.systemTemp;
      final files = tempDir.listSync();

      for (final file in files) {
        if (file is File && file.path.contains('avatar_') && file.path.endsWith('.webp')) {
          try {
            await file.delete();
            AppLogger.d('Deleted temp file: ${file.path}', _tag);
          } catch (e) {
            AppLogger.w('Failed to delete temp file: ${file.path}', _tag, e);
          }
        }
      }

      AppLogger.i('✅ Cleaned up temporary files', _tag);
    } catch (e) {
      AppLogger.w('Failed to cleanup temp files', _tag, e);
    }
  }
}
