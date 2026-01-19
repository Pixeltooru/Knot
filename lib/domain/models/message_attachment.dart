/// 📎 Модель для attachments (фото, видео, файлы) в сообщениях
/// 
/// Поддерживает:
/// - 📷 Фото (image/jpeg, image/png, image/webp)
/// - 🎥 Видео (video/mp4, video/webm)
/// - 📄 Файлы (PDF, документы, архивы)
library;

class MessageAttachment {
  /// Уникальный ID файла
  final String fileId;
  
  /// Имя файла с расширением
  final String fileName;
  
  /// Размер файла в байтах
  final int fileSize;
  
  /// MIME тип (image/jpeg, video/mp4, application/pdf и т.д.)
  final String mimeType;
  
  /// Тип attachment: 'image', 'video', 'file'
  final String attachmentType;
  
  /// URL для скачивания файла (заполняется сервером)
  final String? fileUrl;
  
  /// URL для превью (заполняется сервером для фото/видео)
  final String? thumbnailUrl;
  
  /// Ширина изображения/видео в пиксельях
  final int? width;
  
  /// Высота изображения/видео в пиксельях
  final int? height;
  
  /// Длительность видео в миллисекундах
  final int? durationMs;
  
  /// Локальный путь к файлу (для загрузки)
  final String? localPath;
  
  /// Зашифрован ли файл на сервере
  final bool isEncrypted;
  
  /// ID ключа шифрования
  final String? encryptionKeyId;

  MessageAttachment({
    required this.fileId,
    required this.fileName,
    required this.fileSize,
    required this.mimeType,
    required this.attachmentType,
    this.fileUrl,
    this.thumbnailUrl,
    this.width,
    this.height,
    this.durationMs,
    this.localPath,
    this.isEncrypted = true,
    this.encryptionKeyId,
  });

  /// Копировать с изменениями
  MessageAttachment copyWith({
    String? fileId,
    String? fileName,
    int? fileSize,
    String? mimeType,
    String? attachmentType,
    String? fileUrl,
    String? thumbnailUrl,
    int? width,
    int? height,
    int? durationMs,
    String? localPath,
    bool? isEncrypted,
    String? encryptionKeyId,
  }) {
    return MessageAttachment(
      fileId: fileId ?? this.fileId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      attachmentType: attachmentType ?? this.attachmentType,
      fileUrl: fileUrl ?? this.fileUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      width: width ?? this.width,
      height: height ?? this.height,
      durationMs: durationMs ?? this.durationMs,
      localPath: localPath ?? this.localPath,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptionKeyId: encryptionKeyId ?? this.encryptionKeyId,
    );
  }

  /// Преобразовать в JSON для отправки на сервер
  Map<String, dynamic> toJson() {
    return {
      'file_id': fileId,
      'file_name': fileName,
      'file_size': fileSize,
      'mime_type': mimeType,
      'attachment_type': attachmentType,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'duration_ms': durationMs,
    };
  }

  /// Создать из JSON (от сервера)
  factory MessageAttachment.fromJson(Map<String, dynamic> json) {
    return MessageAttachment(
      fileId: json['file_id'] as String,
      fileName: json['file_name'] as String,
      fileSize: json['file_size'] as int,
      mimeType: json['mime_type'] as String,
      attachmentType: json['attachment_type'] as String,
      fileUrl: json['file_url'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      width: json['width'] as int?,
      height: json['height'] as int?,
      durationMs: json['duration_ms'] as int?,
      isEncrypted: json['is_encrypted'] as bool? ?? true,
      encryptionKeyId: json['encryption_key_id'] as String?,
    );
  }

  /// Проверить, является ли фото
  bool get isImage => attachmentType == 'image';
  
  /// Проверить, является ли видео
  bool get isVideo => attachmentType == 'video';
  
  /// Проверить, является ли файл
  bool get isFile => attachmentType == 'file';
  
  /// Получить размер в MB
  double get sizeInMB => fileSize / (1024 * 1024);
  
  /// Получить размер в KB
  double get sizeInKB => fileSize / 1024;
  
  /// Форматированный размер (1.5 MB, 500 KB и т.д.)
  String get formattedSize {
    if (sizeInMB >= 1) {
      return '${(sizeInMB).toStringAsFixed(1)} MB';
    } else if (sizeInKB >= 1) {
      return '${(sizeInKB).toStringAsFixed(1)} KB';
    } else {
      return '$fileSize B';
    }
  }
  
  /// Получить расширение файла
  String get extension {
    final parts = fileName.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }
  
  /// Получить имя файла без расширения
  String get nameWithoutExtension {
    final parts = fileName.split('.');
    return parts.length > 1 ? parts.sublist(0, parts.length - 1).join('.') : fileName;
  }

  @override
  String toString() => 'MessageAttachment(fileId: $fileId, fileName: $fileName, size: $formattedSize, type: $attachmentType)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageAttachment &&
          runtimeType == other.runtimeType &&
          fileId == other.fileId &&
          fileName == other.fileName;

  @override
  int get hashCode => fileId.hashCode ^ fileName.hashCode;
}
