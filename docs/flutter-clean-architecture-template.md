# Flutter Clean Architecture – Optimized Template

> English · [Tiếng Việt](flutter-clean-architecture-template_vi.md)

Compiled from 2 projects in this repo (`dbestech/education_app`, `RivaanRanawat/blog_app`) and these sources:
- Flutter official – [Architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations), [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result)
- Very Good Ventures – [Feature-First Clean Architecture](https://verygood.ventures/blog/feature-first-clean-architecture/)
- Code with Andrea – [Feature-first vs layer-first](https://codewithandrea.com/articles/flutter-project-structure)
- Reso Coder – [Flutter TDD Clean Architecture](https://resocoder.com/flutter-clean-architecture-tdd)

## 0. Principles (read before coding)

1. **Feature-first**: `lib/features/<feature>/{data,domain,presentation}`. Layer-first is only fine when the app has ≤ 3 features.
2. **Dependency rule**: `presentation → domain ← data`. Domain is **pure Dart** (no Flutter, Firebase, Supabase, dio… imports). Presentation **never** imports `data/`.
3. **Exceptions stop at the repository**: the data source throws `XxxException`, the repository catches it and returns `Left(Failure)`. From domain upward there is only `Either`, no `try/catch`.
4. **Strict types**: no bare `Future<Either>`, no `dynamic` params, no nullable params.
5. **Everything is comparable** (Entity, Params, Failure, State use `Equatable`), so they can be tested with `expect` / `bloc_test`.
6. **Use cases are optional** (the Flutter team rates them "conditional"). Convention here: always have a use case for consistency while learning; in a real app, a use case that only forwards 1:1 can be skipped and the Bloc can call the repository directly.

## 1. Packages

```bash
fvm flutter pub add fpdart equatable flutter_bloc get_it
fvm flutter pub add dev:mocktail dev:bloc_test
```

- **fpdart** instead of **dartz**: dartz is barely maintained anymore, fpdart supports Dart 3 better. The `Either/Left/Right/fold` API is identical.
- **mocktail** instead of mockito: no `build_runner` needed.
- To drop the FP package entirely: write your own `sealed class Result<T>` following Flutter's official guide (see link above). The other layers stay the same.

## 2. Folder structure

```
lib/
├── core/
│   ├── error/
│   │   ├── exceptions.dart        # ServerException, CacheException, NetworkException
│   │   └── failures.dart          # sealed Failure + subclasses
│   ├── network/
│   │   └── connection_checker.dart
│   ├── usecase/
│   │   └── usecase.dart           # UseCase<T, P>, NoParams
│   └── utils/
│       └── typedefs.dart          # ResultFuture<T>, ResultVoid, DataMap
├── features/
│   └── auth/
│       ├── domain/                # ← pure Dart
│       │   ├── entities/user.dart
│       │   ├── repositories/auth_repository.dart
│       │   └── usecases/sign_in.dart
│       ├── data/
│       │   ├── datasources/auth_remote_data_source.dart
│       │   ├── models/user_model.dart
│       │   ├── mappers/user_mapper.dart      # extension toEntity()
│       │   └── repositories/auth_repository_impl.dart
│       └── presentation/
│           ├── bloc/ (or cubit/)
│           ├── pages/
│           └── widgets/
├── injection_container.dart       # get_it, one _initXxx() function per feature
└── main.dart

test/                              # exact mirror of lib/
└── features/auth/{domain,data,presentation}/...
```

## 3. Core

### `core/utils/typedefs.dart`
```dart
import 'package:fpdart/fpdart.dart';
import '../error/failures.dart';

typedef ResultFuture<T> = Future<Either<Failure, T>>;
typedef ResultVoid = ResultFuture<Unit>;   // use unit instead of null
typedef DataMap = Map<String, dynamic>;
```

### `core/error/exceptions.dart`
```dart
import 'package:equatable/equatable.dart';

class ServerException extends Equatable implements Exception {
  const ServerException({required this.message, this.statusCode});
  final String message;
  final String? statusCode;
  @override
  List<Object?> get props => [message, statusCode];
}

class CacheException extends Equatable implements Exception {
  const CacheException({required this.message});
  final String message;
  @override
  List<Object?> get props => [message];
}
```

### `core/error/failures.dart`
```dart
import 'package:equatable/equatable.dart';
import 'exceptions.dart';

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

final class CacheFailure extends Failure {
  const CacheFailure({required super.message});
}

final class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'No internet connection'])
      : super(message: message);
}
```
> `sealed` lets the UI `switch (failure)` exhaustively over every case; a missing case is a compiler error.

### `core/usecase/usecase.dart`
```dart
import '../utils/typedefs.dart';

abstract interface class UseCase<T, Params> {
  ResultFuture<T> call(Params params);
}

/// Use when the use case takes no parameters: `UseCase<User, NoParams>`
final class NoParams {
  const NoParams();
}
```
> One interface + `NoParams` instead of two classes `WithParams/WithoutParams`: less code, and the Bloc always calls `useCase(params)` the same way.

## 4. Domain (pure Dart)

### `entities/user.dart`
```dart
import 'package:equatable/equatable.dart';

class User extends Equatable {
  const User({required this.id, required this.email, required this.name});
  final String id;
  final String email;
  final String name;

  @override
  List<Object?> get props => [id, email, name];   // compare every field, don't use .length
}
```

### `repositories/auth_repository.dart`
```dart
abstract interface class AuthRepository {
  ResultFuture<User> signIn({required String email, required String password});
  ResultFuture<User> currentUser();
  ResultVoid signOut();
}
```

### `usecases/sign_in.dart`
```dart
class SignIn implements UseCase<User, SignInParams> {
  const SignIn(this._repository);
  final AuthRepository _repository;

  @override
  ResultFuture<User> call(SignInParams params) =>
      _repository.signIn(email: params.email, password: params.password);
}

class SignInParams extends Equatable {
  const SignInParams({required this.email, required this.password});
  const SignInParams.empty() : this(email: '', password: '');   // for registerFallbackValue
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
}
```

## 5. Data

### `models/user_model.dart`: handles JSON only, does **not** extend Entity
```dart
class UserModel {
  const UserModel({required this.id, required this.email, required this.name});
  final String id;
  final String email;
  final String name;

  factory UserModel.fromJson(DataMap json) => UserModel(
        id: json['id'] as String,
        email: json['email'] as String? ?? '',
        name: json['name'] as String? ?? '',
      );

  DataMap toJson() => {'id': id, 'email': email, 'name': name};
}
```

### `mappers/user_mapper.dart`
```dart
extension UserModelX on UserModel {
  User toEntity() => User(id: id, email: email, name: name);
}
```

### `datasources/auth_remote_data_source.dart`
```dart
abstract interface class AuthRemoteDataSource {
  Future<UserModel> signIn({required String email, required String password});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._client);   // SupabaseClient / FirebaseAuth / Dio
  final SupabaseClient _client;

  @override
  Future<UserModel> signIn({required String email, required String password}) async {
    try {
      final res = await _client.auth.signInWithPassword(email: email, password: password);
      final user = res.user;
      if (user == null) {
        throw const ServerException(message: 'User not found', statusCode: '404');
      }
      return UserModel.fromJson(user.toJson());
    } on ServerException {
      rethrow;                                         // don't re-wrap our own exception
    } on AuthException catch (e) {                     // SDK-specific error
      throw ServerException(message: e.message, statusCode: e.statusCode);
    } catch (e) {
      throw ServerException(message: e.toString(), statusCode: '500');
    }
  }
}
```

### `repositories/auth_repository_impl.dart`
```dart
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._connection);
  final AuthRemoteDataSource _remote;
  final ConnectionChecker _connection;

  @override
  ResultFuture<User> signIn({required String email, required String password}) async {
    if (!await _connection.isConnected) return const Left(NetworkFailure());
    try {
      final model = await _remote.signIn(email: email, password: password);
      return Right(model.toEntity());
    } on ServerException catch (e) {
      return Left(ServerFailure.fromException(e));
    }
  }
  // ...
}
```

## 6. Presentation

### Cubit (enough for most features; use Bloc when you need debounce/transformers or event tracing)
```dart
// auth_state.dart
sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}
final class AuthInitial extends AuthState { const AuthInitial(); }
final class AuthLoading extends AuthState { const AuthLoading(); }
final class AuthSuccess extends AuthState {
  const AuthSuccess(this.user);
  final User user;                                   // Entity, not Model
  @override
  List<Object?> get props => [user];
}
final class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

// auth_cubit.dart
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required SignIn signIn})
      : _signIn = signIn,
        super(const AuthInitial());
  final SignIn _signIn;

  Future<void> signIn(String email, String password) async {
    emit(const AuthLoading());
    final result = await _signIn(SignInParams(email: email, password: password));
    emit(result.fold(
      (f) => AuthError(f.errorMessage),
      AuthSuccess.new,
    ));
  }
}
```

### Page: use `switch` on the sealed state
```dart
BlocConsumer<AuthCubit, AuthState>(
  listener: (context, state) {
    if (state case AuthError(:final message)) showSnackBar(context, message);
    if (state is AuthSuccess) context.go('/home');
  },
  builder: (context, state) => switch (state) {
    AuthLoading() => const Center(child: CircularProgressIndicator()),
    _ => SignInForm(onSubmit: context.read<AuthCubit>().signIn),
  },
);
```
> ❌ No `state.user as UserModel`, no calling `FirebaseAuth.instance`/`Supabase.instance` inside widgets.

## 7. Dependency injection: `injection_container.dart`
```dart
final sl = GetIt.instance;

Future<void> init() async {
  // external
  sl.registerLazySingleton(() => Supabase.instance.client);
  sl.registerLazySingleton<ConnectionChecker>(() => ConnectionCheckerImpl(InternetConnection()));
  _initAuth();
}

void _initAuth() {
  sl
    // presentation: factory → a new instance on every lookup
    ..registerFactory(() => AuthCubit(signIn: sl()))
    // domain
    ..registerLazySingleton(() => SignIn(sl()))
    // data
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl(), sl()))
    ..registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(sl()));
}
```

## 8. Tests (mirror `lib/`), one style per layer

| Layer | Mock | Verify |
|---|---|---|
| UseCase | Repository | calls the right repo with the right arguments, returns the `Either` unchanged |
| Repository | DataSource, ConnectionChecker | exception → correct `Failure`; model → entity; offline → `NetworkFailure` |
| DataSource | SDK client | response → model; SDK error → `ServerException` |
| Model | — | `fromJson`/`toJson` with JSON fixtures in `test/fixtures/` |
| Cubit/Bloc | UseCase | `blocTest`: `[Loading, Success]` / `[Loading, Error]` |

```dart
class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late SignIn usecase;
  late MockAuthRepository repo;
  const params = SignInParams(email: 'a@b.c', password: '123');
  const user = User(id: '1', email: 'a@b.c', name: 'A');

  setUp(() {
    repo = MockAuthRepository();
    usecase = SignIn(repo);
  });

  test('forwards call to repository and returns its result', () async {
    when(() => repo.signIn(email: any(named: 'email'), password: any(named: 'password')))
        .thenAnswer((_) async => const Right(user));

    final result = await usecase(params);

    expect(result, const Right<Failure, User>(user));
    verify(() => repo.signIn(email: params.email, password: params.password)).called(1);
    verifyNoMoreInteractions(repo);
  });
}
```

## 9. Checklist when adding a feature

1. `domain/entities`: Entity + Equatable
2. `domain/repositories`: `abstract interface class` returning `ResultFuture`
3. `domain/usecases`: 1 file per use case, Equatable Params + `.empty()`
4. `data/models` + `data/mappers`
5. `data/datasources`: interface + impl, throws only `XxxException`
6. `data/repositories`: check connectivity, `try/catch` → `Left(Failure)`
7. `presentation`: sealed state + Equatable, Cubit/Bloc depends only on use cases
8. `injection_container.dart`: add `_initXxx()`
9. Tests per the table in section 8 (write domain tests first: TDD)
10. `fvm flutter analyze` is clean

## 10. Anti-patterns found in this repo

| Found in | Problem | Fix |
|---|---|---|
| ecommerce_clone | `Future<Either>`, `UseCase<Either, dynamic>` | `ResultFuture<T>` + typed Params |
| blog_app | `call({Params? params})` → `params!` | Required Params |
| blog_app | 1 generic `Failure`, not Equatable | sealed Failure hierarchy |
| blog_app | `catch (e)` re-wraps even our own `ServerException` | `on ServerException { rethrow; }` |
| education_app | `Model extends Entity` | Separate Model + mapper |
| education_app | UI `as LocalUserModel`, calls `FirebaseAuth.instance` | UI only knows Entity + Cubit |
| education_app | `props` uses `list.length` | compare the whole list |
| education_app | `dynamic userData` | split use cases / typed Params |
