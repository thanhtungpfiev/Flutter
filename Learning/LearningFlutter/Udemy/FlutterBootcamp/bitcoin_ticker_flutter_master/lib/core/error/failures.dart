import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure({required this.message, this.statusCode});

  /// Shown to the user as is.
  final String message;

  /// HTTP status, for debugging only; never part of the user-facing text.
  final String? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}

final class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.statusCode});

  ServerFailure.fromException(ServerException e)
    : this(message: e.message, statusCode: e.statusCode);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'No internet connection'])
    : super(message: message);

  NetworkFailure.fromException(NetworkException e) : this(e.message);
}

final class CacheFailure extends Failure {
  const CacheFailure({required super.message});

  CacheFailure.fromException(CacheException e) : this(message: e.message);
}
