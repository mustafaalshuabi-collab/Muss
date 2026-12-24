/// Base type for all domain-level failures. Failures are values, not crashes;
/// UI layers translate them into localized, actionable messages.
abstract class Failure implements Exception {
  const Failure(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code = 'validation'});
}

class AccountingFailure extends Failure {
  const AccountingFailure(super.message, {super.code = 'accounting'});
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {super.code = 'permission'});
}

class PeriodClosedFailure extends Failure {
  const PeriodClosedFailure(super.message, {super.code = 'period_closed'});
}

class ImmutableRecordFailure extends Failure {
  const ImmutableRecordFailure(super.message, {super.code = 'immutable'});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code = 'not_found'});
}

class ConflictFailure extends Failure {
  const ConflictFailure(super.message, {super.code = 'conflict'});
}

class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.code = 'storage'});
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.code = 'network'});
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
