/// Базовый интерфейс для Use Case без параметров
abstract class UseCaseNoParams<T> {
  Future<T> call();
}

/// Базовый интерфейс для Use Case с параметрами
/// T - тип возвращаемого значения (внутри UseCaseResult)
/// Params - тип параметров
abstract class UseCase<T, Params> {
  Future<UseCaseResult<T>> call(Params params);
}

/// Алиас для обратной совместимости
typedef UseCaseWithParams<T, Params> = UseCase<T, Params>;

/// Базовый интерфейс для синхронного Use Case
abstract class SyncUseCase<T> {
  T call();
}

/// Базовый интерфейс для синхронного Use Case с параметрами
abstract class SyncUseCaseWithParams<T, Params> {
  T call(Params params);
}

/// Результат выполнения Use Case
class UseCaseResult<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  const UseCaseResult._({
    this.data,
    this.error,
    required this.isSuccess,
  });

  factory UseCaseResult.success(T? data) => UseCaseResult._(
    data: data,
    isSuccess: true,
  );

  factory UseCaseResult.failure(String error) => UseCaseResult._(
    error: error,
    isSuccess: false,
  );

  /// Выполнить действие в зависимости от результата
  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(String error) onFailure,
  }) {
    if (isSuccess && data != null) {
      return onSuccess(data as T);
    } else {
      return onFailure(error ?? 'Unknown error');
    }
  }
}

/// Параметры для пагинации
class PaginationParams {
  final int page;
  final int limit;
  final int? offset;

  PaginationParams({
    this.page = 1,
    this.limit = 50,
    this.offset,
  });

  int get calculatedOffset => offset ?? (page - 1) * limit;
}