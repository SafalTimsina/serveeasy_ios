import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message); // 400
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message); // 401
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message); // 404
}

class SlotConflictFailure extends Failure {
  const SlotConflictFailure(super.message); // 409
}

class ServerFailure extends Failure {
  const ServerFailure(super.message); // 500
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class PlatformFailure extends Failure {
  const PlatformFailure(this.code, super.message);

  /// PERMISSION_DENIED, LOCATION_UNAVAILABLE, KEYCHAIN_ERROR, ...
  final String code;
  @override
  List<Object?> get props => [code, message];
}
