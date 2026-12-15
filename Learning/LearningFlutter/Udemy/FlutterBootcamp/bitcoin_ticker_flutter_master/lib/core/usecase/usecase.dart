import 'package:bitcoin_ticker/core/utils/typedefs.dart';

abstract interface class UseCase<T, Params> {
  ResultFuture<T> call(Params params);
}

/// Use when the use case takes no parameters: `UseCase<T, NoParams>`.
final class NoParams {
  const NoParams();
}
