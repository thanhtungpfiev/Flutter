# Flutter Clean Architecture – Template tối ưu

> [English](flutter-clean-architecture-template.md) · Tiếng Việt

Tổng hợp từ 2 project trong repo (`dbestech/education_app`, `RivaanRanawat/blog_app`) và các nguồn:
- Flutter official – [Architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations), [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result)
- Very Good Ventures – [Feature-First Clean Architecture](https://verygood.ventures/blog/feature-first-clean-architecture/)
- Code with Andrea – [Feature-first vs layer-first](https://codewithandrea.com/articles/flutter-project-structure)
- Reso Coder – [Flutter TDD Clean Architecture](https://resocoder.com/flutter-clean-architecture-tdd)

## 0. Nguyên tắc (đọc trước khi code)

1. **Feature-first**: `lib/features/<feature>/{data,domain,presentation}`. Layer-first chỉ ổn khi app có ≤ 3 feature.
2. **Dependency rule**: `presentation → domain ← data`. Domain là **pure Dart** (không import Flutter, Firebase, Supabase, dio…). Presentation **không bao giờ** import `data/`.
3. **Exception dừng ở repository**: data source ném `XxxException`, repository bắt rồi trả `Left(Failure)`. Từ domain trở lên chỉ có `Either`, không có `try/catch`.
4. **Kiểu chặt**: không `Future<Either>` trơn, không `dynamic` params, không params nullable.
5. **Mọi thứ so sánh được** (Entity, Params, Failure, State dùng `Equatable`), để test bằng `expect` / `bloc_test`.
6. **Use case là tuỳ chọn** (Flutter team xếp "conditional"). Quy ước ở đây: luôn có use case cho nhất quán khi học; ở app thật, use case chỉ chuyển tiếp 1:1 thì có thể cho Bloc gọi thẳng repository.

## 1. Packages

```bash
fvm flutter pub add fpdart equatable flutter_bloc get_it
fvm flutter pub add dev:mocktail dev:bloc_test
```

- **fpdart** thay **dartz**: dartz gần như không còn bảo trì, fpdart hỗ trợ Dart 3 tốt hơn. API `Either/Left/Right/fold` giống hệt.
- **mocktail** thay mockito: không cần `build_runner`.
- Muốn bỏ hẳn package FP: dùng `sealed class Result<T>` tự viết theo hướng dẫn chính thức của Flutter (xem link trên). Các tầng khác giữ nguyên.

## 2. Cấu trúc thư mục

```
lib/
├── core/
│   ├── error/
│   │   ├── exceptions.dart        # ServerException, CacheException, NetworkException
│   │   └── failures.dart          # sealed Failure + các subclass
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
│           ├── bloc/ (hoặc cubit/)
│           ├── pages/
│           └── widgets/
├── injection_container.dart       # get_it, mỗi feature 1 hàm _initXxx()
└── main.dart

test/                              # mirror y hệt lib/
└── features/auth/{domain,data,presentation}/...
```

## 3. Core

### `core/utils/typedefs.dart`
```dart
import 'package:fpdart/fpdart.dart';
import '../error/failures.dart';

typedef ResultFuture<T> = Future<Either<Failure, T>>;
typedef ResultVoid = ResultFuture<Unit>;   // dùng unit thay vì null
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
> `sealed` cho phép UI `switch (failure)` xét đủ mọi case, thiếu case là compiler báo.

### `core/usecase/usecase.dart`
```dart
import '../utils/typedefs.dart';

abstract interface class UseCase<T, Params> {
  ResultFuture<T> call(Params params);
}

/// Dùng khi use case không cần tham số: `UseCase<User, NoParams>`
final class NoParams {
  const NoParams();
}
```
> Một interface + `NoParams` thay vì hai lớp `WithParams/WithoutParams`: ít code hơn, Bloc gọi đồng nhất `useCase(params)`.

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
  List<Object?> get props => [id, email, name];   // so sánh đủ field, không dùng .length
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
  const SignInParams.empty() : this(email: '', password: '');   // cho registerFallbackValue
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
}
```

## 5. Data

### `models/user_model.dart`: chỉ lo JSON, **không** extends Entity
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
      rethrow;                                         // không bọc lại exception của chính mình
    } on AuthException catch (e) {                     // lỗi riêng của SDK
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

### Cubit (đủ cho đa số feature; dùng Bloc khi cần debounce/transformer hoặc trace event)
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
  final User user;                                   // Entity, không phải Model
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

### Page: dùng `switch` trên sealed state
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
> ❌ Không `state.user as UserModel`, không gọi `FirebaseAuth.instance`/`Supabase.instance` trong widget.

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
    // presentation: factory → mỗi lần lấy là instance mới
    ..registerFactory(() => AuthCubit(signIn: sl()))
    // domain
    ..registerLazySingleton(() => SignIn(sl()))
    // data
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl(), sl()))
    ..registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(sl()));
}
```

## 8. Test (mirror `lib/`), mỗi tầng một kiểu

| Tầng | Mock | Kiểm tra |
|---|---|---|
| UseCase | Repository | gọi đúng repo với đúng tham số, trả nguyên `Either` |
| Repository | DataSource, ConnectionChecker | exception → đúng `Failure`; model → entity; offline → `NetworkFailure` |
| DataSource | SDK client | response → model; lỗi SDK → `ServerException` |
| Model | — | `fromJson`/`toJson` với fixture JSON trong `test/fixtures/` |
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

## 9. Checklist khi thêm 1 feature

1. `domain/entities`: Entity + Equatable
2. `domain/repositories`: `abstract interface class` trả `ResultFuture`
3. `domain/usecases`: 1 file/1 use case, Params Equatable + `.empty()`
4. `data/models` + `data/mappers`
5. `data/datasources`: interface + impl, chỉ ném `XxxException`
6. `data/repositories`: check mạng, `try/catch` → `Left(Failure)`
7. `presentation`: sealed state + Equatable, Cubit/Bloc chỉ phụ thuộc use case
8. `injection_container.dart`: thêm `_initXxx()`
9. Test theo bảng mục 8 (viết test domain trước: TDD)
10. `fvm flutter analyze` sạch

## 10. Anti-patterns đã gặp trong repo này

| Gặp ở | Vấn đề | Sửa |
|---|---|---|
| ecommerce_clone | `Future<Either>`, `UseCase<Either, dynamic>` | `ResultFuture<T>` + Params có kiểu |
| blog_app | `call({Params? params})` → `params!` | Params bắt buộc |
| blog_app | 1 `Failure` chung, không Equatable | sealed Failure hierarchy |
| blog_app | `catch (e)` bọc lại cả `ServerException` của chính mình | `on ServerException { rethrow; }` |
| education_app | `Model extends Entity` | Model riêng + mapper |
| education_app | UI `as LocalUserModel`, gọi `FirebaseAuth.instance` | UI chỉ biết Entity + Cubit |
| education_app | `props` dùng `list.length` | so sánh cả list |
| education_app | `dynamic userData` | tách use case / Params có kiểu |
