import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure({required this.message, this.statusCode, this.origin});

  /// Shown to the user as is.
  final String message;

  /// HTTP status, for debugging only; never part of the user-facing text.
  final String? statusCode;

  /// The error behind this failure when nobody has logged it yet. For the log
  /// only: never shown, and left out of [props].
  final ErrorOrigin? origin;

  @override
  List<Object?> get props => [message, statusCode];
}

final class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.statusCode, super.origin});

  ServerFailure.fromException(ServerException e)
    : this(message: e.message, statusCode: e.statusCode, origin: e.origin);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'No internet connection'])
    : super(message: message);

  NetworkFailure.fromException(NetworkException e)
    : super(message: e.message, origin: e.origin);
}

final class CacheFailure extends Failure {
  const CacheFailure({required super.message});

  CacheFailure.fromException(CacheException e) : this(message: e.message);
}
