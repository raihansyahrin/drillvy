import 'app_failure.dart';

sealed class DataState<T> {
  const DataState();
}

final class DataSuccess<T> extends DataState<T> {
  const DataSuccess(this.data);

  final T data;
}

final class DataFailed<T> extends DataState<T> {
  const DataFailed(this.failure);

  final AppFailure failure;
}
