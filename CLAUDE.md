# CLAUDE.md

> English · [Tiếng Việt](CLAUDE_vi.md)

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A personal learning monorepo: many **independent** Flutter/Dart projects, each following a course or tutorial. There is no root workspace, no shared package, and no CI. Work is always scoped to a single project directory.

Layout: `Learning/<LearningFlutter|LearningDart>/<Course or Author>/<project>/`. Course folders include `FlutterGuys`, `dbestech`, `RivaanRanawat`, `NetNinja`, `200Lab`, `FullstackSchool`, `Spellthorn`, `Udemy/...`, `GoogleCodeLabs`, `Example`. One non-Flutter project exists: `Learning/LearningFlutter/dbestech/dbestech_ecomly/dbestech_ecomly_server` (Node/Express + MongoDB backend for the ecomly app).

Recent active work (check `git log` to confirm): `RivaanRanawat/blog_app`, `FlutterGuys/ecommerce_clone`, `dbestech/dbestech_ecomly`, `dbestech/education_app`.

`dbestech/resources/education_app_code_along-*` are copies of the course author's reference code — read them for comparison, don't edit them.

Repo-level docs live in `docs/`: `flutter-clean-architecture-template.md` (the target architecture for every app) and `clean-architecture-migration-plan.md` (ordered checklist of apps to refactor, with deviation scores).

## Commands

`flutter` is **not** on PATH in this environment; Flutter is managed by FVM (`fvm` is on PATH, default SDK 3.27.4). Projects declare different Dart SDK constraints in `pubspec.yaml` (e.g. `blog_app` needs `sdk: ^3.10.0`, newer than the FVM default), so check the constraint before running and pick a matching version with `fvm use <version>` / `fvm flutter ...` if needed. No project has a committed `.fvmrc`.

Run everything from inside the project directory:

```bash
fvm flutter pub get
fvm flutter analyze                       # lints: package:flutter_lints (default analysis_options.yaml)
fvm flutter test                          # all tests
fvm flutter test test/path/to/file_test.dart                 # single file
fvm flutter test test/path/to/file_test.dart --plain-name "test name"   # single test
fvm flutter run -d windows                # most apps also have android/ios targets
fvm dart run build_runner build --delete-conflicting-outputs  # projects using mockito (e.g. weather_clean_architecture_tdd regenerates test/helpers/test_helper.mocks.dart)
```

Node server (`dbestech_ecomly_server`): `npm install` then `npm start` (nodemon `app.js`). Needs a `.env` based on `.env.example`; see `setup-local-mongodb.md` for the local MongoDB setup. No tests.

Testing: most projects only have the default `widget_test.dart`. Real test suites exist in `FlutterGuys/weather_clean_architecture_tdd` (mockito + bloc_test, tests mirror `lib/` layers) and `FlutterGuys/movie_app`.

## Architecture patterns used across projects

Most of the larger projects implement **Clean Architecture** with the same building blocks; learn one and the rest follow:

- **Layers**: `data` (data sources → models → repository impls) / `domain` (entities, abstract repositories, use cases) / `presentation` (Bloc/Cubit, pages, widgets).
  - Feature-first (`lib/features/<feature>/{data,domain,presentation}`) — e.g. `blog_app`.
  - Layer-first (`lib/{data,domain,presentation}/<feature>`) — e.g. `ecommerce_clone` (shared blocs/widgets/helpers live in `lib/common`).
- **Use cases** implement a shared `UseCase<Type, Params>` interface in `lib/core/usecase/` with a single `call(...)` method.
- **Error handling**: repositories return `Either<Failure, T>` (`dartz`); data sources throw exceptions (e.g. `ServerException`) that repositories catch and map to `Failure`.
- **Model ↔ entity mapping** is done via Dart `extension` files in `data/<feature>/extensions/` rather than methods on the model.
- **DI** with `get_it`: a global `sl` in `lib/service_locator.dart` (`initializeDependencies()` called from `main`). Data sources/repositories/use cases are singletons; Cubits/Blocs are `registerFactory` and provided via `MultiBlocProvider` in `main.dart`. When adding a feature, register every new class there in dependency order.
- **State management**: `flutter_bloc` (Cubit or Bloc) in most projects; some older projects (`Example/getx_*`, `ecommerce_clone_getx`, `getx_todo_list`) use GetX instead.
- **Logging**: newer projects have `lib/core/services/logging/` (`LoggingService` abstraction + `AppLoggingService` impl using `logger`, configured by `assets/config/log_config.json`) and an `AppLogger` static facade. Logging is initialized first in `initializeDependencies()`.
- **Responsive UI**: `flutter_screenutil` with `ScreenUtilInit` at the app root (design size 390×844); several apps also target Windows desktop.

### blog_app specifics (most recent project)

- Backend is **Supabase** (auth + DB + storage). Credentials come from a `.env` file loaded with `flutter_dotenv` (keys `SUPABASE_URL`, `SUPABASE_ANON_KEY`, read via `core/secrets/app_secrets.dart`). `.env` is declared as a Flutter asset, so the app fails to build/start without it.
- Offline support: repositories check `ConnectionChecker` (`internet_connection_checker_plus`); blogs are cached locally in a Hive box (`hive` v4 dev, backed by `isar_flutter_libs`) through `BlogLocalDataSource`.
- App-wide signed-in user is held by `AppUserService` (core/services/app_user); `AuthGate` decides the start page.

Firebase is the backend in `ecommerce_clone`, `education_app`, `brew_crew` and others (`firebase_auth`, `cloud_firestore`).

## Conventions

- Commit messages: `<Course/Author> <app> <topic of the lesson>`, e.g. `Ranwat blog app Flutter Local Storage | Hive`, `Flutter_Guys ecommerce Improve log`, `dbestech ecomly server checkout`. One commit per lesson/step.
- Projects are created with `flutter create` defaults (`analysis_options.yaml` = `flutter_lints`, package name = folder name), imports use `package:<app_name>/...`.
- Repo-level Markdown docs (`README`, `CLAUDE`, everything in `docs/`) exist in two languages: `X.md` is English, `X_vi.md` is Vietnamese, each with a language-switch line under the title. Any edit to one must be applied to the other in the same commit. Per-project READMEs from `flutter create` or course authors are not translated.
