import 'package:equatable/equatable.dart';

class ServerException extends Equatable implements Exception {
  const ServerException({required this.message, this.statusCode});

  final String message;
  final String? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}

/// The request never reached the server (offline, DNS/proxy failure, timeout).
class NetworkException extends Equatable implements Exception {
  const NetworkException({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}
