import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:fpdart/fpdart.dart';

typedef ResultFuture<T> = Future<Either<Failure, T>>;
typedef ResultVoid = ResultFuture<Unit>;
typedef DataMap = Map<String, dynamic>;

/// The current time, injected so tests can fix it.
typedef Clock = DateTime Function();
