/// A minimal three-state result type used by repositories so the UI can
/// render loading / data / error without leaking exceptions.
///
/// Kept small on purpose; we don't need full Riverpod-style AsyncValue here.
sealed class AsyncResult<T> {
  const AsyncResult();

  R when<R>({
    required R Function() loading,
    required R Function(T data) data,
    required R Function(Object error) error,
  }) {
    final v = this;
    if (v is AsyncLoading<T>) return loading();
    if (v is AsyncData<T>) return data(v.value);
    if (v is AsyncError<T>) return error(v.error);
    throw StateError('unreachable');
  }
}

class AsyncLoading<T> extends AsyncResult<T> {
  const AsyncLoading();
}

class AsyncData<T> extends AsyncResult<T> {
  const AsyncData(this.value);
  final T value;
}

class AsyncError<T> extends AsyncResult<T> {
  const AsyncError(this.error);
  final Object error;
}
