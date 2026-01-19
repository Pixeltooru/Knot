/// 📎 Riverpod провайдер для работы с файлами
/// 
/// Предоставляет:
/// - Выбор фото, видео, файлов
/// - Управление attachments в сообщениях
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/file_picker_service.dart';
import '../../domain/models/message_attachment.dart';

/// Провайдер для FilePickerService
final filePickerServiceProvider = Provider((ref) {
  return FilePickerService();
});

/// Состояние загрузки файла
class FileUploadState {
  final bool isLoading;
  final double progress;  // 0.0 - 1.0
  final String? error;
  final MessageAttachment? attachment;

  FileUploadState({
    this.isLoading = false,
    this.progress = 0.0,
    this.error,
    this.attachment,
  });

  FileUploadState copyWith({
    bool? isLoading,
    double? progress,
    String? error,
    MessageAttachment? attachment,
  }) {
    return FileUploadState(
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      error: error ?? this.error,
      attachment: attachment ?? this.attachment,
    );
  }
}

/// Провайдер для управления состоянием загрузки файла
final fileUploadStateProvider = StateNotifierProvider.family<
    FileUploadStateNotifier,
    FileUploadState,
    String
>((ref, fileId) {
  return FileUploadStateNotifier();
});

class FileUploadStateNotifier extends StateNotifier<FileUploadState> {
  FileUploadStateNotifier() : super(FileUploadState());

  void startLoading() {
    state = state.copyWith(isLoading: true, error: null);
  }

  void updateProgress(double progress) {
    state = state.copyWith(progress: progress);
  }

  void completeLoading(MessageAttachment attachment) {
    state = state.copyWith(
      isLoading: false,
      progress: 1.0,
      attachment: attachment,
    );
  }

  void failLoading(String error) {
    state = state.copyWith(
      isLoading: false,
      error: error,
    );
  }

  void reset() {
    state = FileUploadState();
  }
}

/// Провайдер для списка выбранных attachments
final selectedAttachmentsProvider = StateNotifierProvider<
    SelectedAttachmentsNotifier,
    List<MessageAttachment>
>((ref) {
  return SelectedAttachmentsNotifier();
});

class SelectedAttachmentsNotifier extends StateNotifier<List<MessageAttachment>> {
  SelectedAttachmentsNotifier() : super([]);

  void addAttachment(MessageAttachment attachment) {
    state = [...state, attachment];
  }

  void removeAttachment(String fileId) {
    state = state.where((a) => a.fileId != fileId).toList();
  }

  void clearAll() {
    state = [];
  }

  void updateAttachment(MessageAttachment attachment) {
    state = [
      for (final a in state)
        if (a.fileId == attachment.fileId) attachment else a
    ];
  }
}

/// Провайдер для проверки, поддерживается ли MIME тип
final isSupportedMimeTypeProvider = Provider.family<bool, String>((ref, mimeType) {
  final filePickerService = ref.watch(filePickerServiceProvider);
  return filePickerService.isSupportedMimeType(mimeType);
});
