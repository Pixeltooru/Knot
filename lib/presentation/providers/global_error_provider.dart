import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/exceptions/app_exception.dart';

/// Global Error Provider
final globalErrorProvider = StateNotifierProvider<GlobalErrorNotifier, AppException?>((ref) {
  return GlobalErrorNotifier();
});

class GlobalErrorNotifier extends StateNotifier<AppException?> {
  GlobalErrorNotifier() : super(null);

  void setError(AppException error) {
    state = error;
  }

  void clearError() {
    state = null;
  }
}