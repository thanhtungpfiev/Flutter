# CLAUDE.md — blog_app

- Backend is **Supabase** (auth + DB + storage). Credentials come from a `.env` file loaded with `flutter_dotenv` (keys `SUPABASE_URL`, `SUPABASE_ANON_KEY`, read via `core/secrets/app_secrets.dart`). `.env` is declared as a Flutter asset, so the app fails to build/start without it.
- Offline support: repositories check `ConnectionChecker` (`internet_connection_checker_plus`); blogs are cached locally in a Hive box (`hive` v4 dev, backed by `isar_flutter_libs`) through `BlogLocalDataSource`.
- App-wide signed-in user is held by `AppUserService` (core/services/app_user); `AuthGate` decides the start page.
