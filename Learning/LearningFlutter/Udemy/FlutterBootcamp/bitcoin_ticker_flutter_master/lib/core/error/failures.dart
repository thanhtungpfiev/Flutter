import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure({required this.message, this.statusCode});

  final String message;
  final String? statusCode;

  String get errorMessage =>
      statusCode == null ? message : '$statusCode Error: $message';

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
