/// Base type for all domain-level failures. Failures are values, not crashes;
/// UI layers translate them into localized, actionable messages.
abstract class Failure implements Exception {
  const Failure({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

class ValidationFailure extends Failure {
  const ValidationFailure(String message, {super.code = 'validation'})
    : super(message: message);
}

class AccountingFailure extends Failure {
  const AccountingFailure(String message, {super.code = 'accounting'})
    : super(message: message);
}

class PermissionFailure extends Failure {
  const PermissionFailure(String message, {super.code = 'permission'})
    : super(message: message);
}

class PeriodClosedFailure extends Failure {
  const PeriodClosedFailure(String message, {super.code = 'period_closed'})
    : super(message: message);
}

class ImmutableRecordFailure extends Failure {
  const ImmutableRecordFailure(String message, {super.code = 'immutable'})
    : super(message: message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(String message, {super.code = 'not_found'})
    : super(message: message);
}

class ConflictFailure extends Failure {
  const ConflictFailure(String message, {super.code = 'conflict'})
    : super(message: message);
}

class StorageFailure extends Failure {
  const StorageFailure(String message, {super.code = 'storage'})
    : super(message: message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(String message, {super.code = 'network'})
    : super(message: message);
}

/// Wraps an operation's outcome without throwing across layer boundaries.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;
  const factory Result.err(Failure failure) = Err<T>;

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T get value => switch (this) {
    Ok<T>(:final T value) => value,
    Err<T>() => throw StateError('Tried to read value of an Err result'),
  };

  Failure get failure => switch (this) {
    Ok<T>() => throw StateError('Tried to read failure of an Ok result'),
    Err<T>(:final Failure failure) => failure,
  };

  R fold<R>(R Function(T value) onOk, R Function(Failure failure) onErr) =>
      switch (this) {
        Ok<T>(:final T value) => onOk(value),
        Err<T>(:final Failure failure) => onErr(failure),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  @override
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  @override
  final Failure failure;
}
