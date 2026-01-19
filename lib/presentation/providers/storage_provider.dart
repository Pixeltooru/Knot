import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/storage_service.dart';

/// Provider для StorageService
final storageServiceProvider = Provider<StorageServiceExtended>((ref) {
  return StorageServiceExtended();
});
