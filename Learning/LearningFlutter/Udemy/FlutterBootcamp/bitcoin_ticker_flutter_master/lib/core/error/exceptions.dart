import 'package:equatable/equatable.dart';

/// The error behind an exception of the app. For the log only: never shown,
/// and left out of `props`. [response] is what is known of the HTTP response,
/// `null` when none came.
typedef ErrorOrigin = ({Object error, StackTrace stackTrace, String? response});

class ServerException extends Equatable implements Exception {
  const ServerException({required this.message, this.statusCode, this.origin});

  final String message;
  final String? statusCode;
  final ErrorOrigin? origin;

  @override
  List<Object?> get props => [message, statusCode];
}

/// The request never reached the server (offline, DNS/proxy failure, timeout).
class NetworkException extends Equatable implements Exception {
  const NetworkException({required this.message, this.origin});

  final String message;
  final ErrorOrigin? origin;

  @override
  List<Object?> get props => [message];
}

/// Reading or writing data saved on this machine failed.
class CacheException extends Equatable implements Exception {
  const CacheException({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}
