/// A tiny Result type used across the app to keep error handling explicit
/// without pulling in a third-party dependency.
class AppResult<T> {
  final T? data;
  final Object? error;
  final StackTrace? stackTrace;

  const AppResult._({this.data, this.error, this.stackTrace});

  factory AppResult.success(T value) => AppResult._(data: value);

  factory AppResult.failure(Object error, [StackTrace? stackTrace]) =>
      AppResult._(error: error, stackTrace: stackTrace);

  bool get isSuccess => error == null;
  bool get isFailure => !isSuccess;

  R fold<R>(R Function(T value) onSuccess, R Function(Object error) onFailure) =>
      isSuccess ? onSuccess(data as T) : onFailure(error!);

  T? get dataOrNull => isSuccess ? data : null;
}
