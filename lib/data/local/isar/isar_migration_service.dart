import '../../../core/utils/logger.dart';

/// Сервис миграции данных из SharedPreferences/SecureStorage в Isar
/// Выполняется один раз при первом запуске после обновления
class IsarMigrationService {
  static const String _tag = 'IsarMigration';
  
  /// Выполнить миграцию данных (больше не нужна, всё уже в Isar)
  static Future<void> migrate() async {
    AppLogger.d('✅ Isar migration skipped - all data already migrated to Isar', _tag);
  }
  
  /// Сбросить флаг миграции (для тестирования) - больше не используется
  static Future<void> resetMigration() async {
    AppLogger.i('🔄 Migration reset skipped - no longer needed', _tag);
  }
}