# Clean Architecture template migration plan

> English · [Tiếng Việt](clean-architecture-migration-plan_vi.md)

> Template: [flutter-clean-architecture-template.md](flutter-clean-architecture-template.md)
> Created: 2026-12-03 · Deviation scored: 2026-12-10 · Status: **in progress** (1/20)

## Decisions

- [x] **GetX apps** (#5, #10–14, #17, #20): keep GetX in presentation (domain/data follow the template), or move fully to Cubit?
  - **Decided 2026-12-11: move fully to Cubit, except #20.** One presentation style across the apps is the point of a reference template; GetX also brings its own DI (`Get.put`) and navigation, which would split DI between `get_it` and GetX. #20 keeps GetX in presentation on purpose: it is the GetX twin of #19, so the pair shares the same domain/data and differs only in presentation, a living example of the dependency rule. Converting it to Cubit would just make a copy of #19.
- [x] **Apps still being followed along a course** (`blog_app`, `education_app`, `ecommerce_clone`): refactor now, or after finishing the course? (refactoring early → code diverges from the videos)
  - **Decided 2026-12-11: refactor now.** From here on, course videos are only a reference for features and coding ideas; the architecture always follows the template. Code diverging from the videos is accepted.

## List — easiest → hardest

Lines = lines of Dart in `lib/`. The order is an estimate; the apps have not been read in detail.

**Deviation** = number of template criteria already met (out of 11) · rank from least deviating (1) to most deviating (11); `—` = no architecture yet. Scoring is explained in [Deviation from the template](#deviation-from-the-template).

### Tier 1 — Already Clean Architecture, only needs aligning with the template

| # | Done | App | Lines | Deviation | To do |
|---|---|---|---|---|---|
| 1 | [ ] | `FlutterGuys/weather_clean_architecture_tdd` | 595 | ~5.5/11 · rank 3 | dartz → fpdart, mockito → mocktail, Failure + Equatable, add a `UseCase` interface, separate Model from Entity. 7 tests act as a safety net |
| 2 | [ ] | `FlutterGuys/movie_app` | 679 | ~5/11 · rank 4 | Same as above, plus give `Failure` some content (currently empty). 6 tests |
| 3 | [ ] | `FlutterGuys/clean_architecture_v2` | 932 | ~4/11 · rank 7 | **Layer-first** (`lib/src/{data,domain,presentation}`), no UseCase, no `Either`, cubit imports `dio` |
| 4 | [ ] | `FlutterGuys/netflix` | 1170 | ~2.5/11 · rank 8 | Domain imports data Models, use cases call `sl<>()` internally, 18 untyped `Future<Either>` |
| 5 | [ ] | `FlutterGuys/clean_architecture` | 1383 | ~4.5/11 · rank 6 | Hand-rolled `DataState` → `Either`, state imports `dio`, merge GetX + Bloc into Bloc |
| 6 | [ ] | `RivaanRanawat/blog_app` | 2955 | ~6.5/11 · rank 2 | Drop `dynamic`/`params!` from use cases, Failure hierarchy + Equatable, add `ResultFuture` typedef, write tests |

### Tier 2 — Small apps that call an API, build the architecture from scratch

| # | Done | App | Lines | Deviation | Notes |
|---|---|---|---|---|---|
| 7 | [x] | `Udemy/.../bitcoin_ticker_flutter_master` | 211 | — | http, 1 screen. **Do this first** to practise from zero |
| 8 | [ ] | `NetNinja/world_time` | 251 | — | http |
| 9 | [ ] | `Udemy/.../clima_flutter_master` | 472 | — | http + geolocator (2 data sources) |
| 10 | [ ] | `Example/getx_joke` | 442 | — | dio, GetX |
| 11 | [ ] | `dbestech/flutter_payment_app` | 964 | — | http, GetX |

### Tier 3 — Medium size, local storage

| # | Done | App | Lines | Deviation | Notes |
|---|---|---|---|---|---|
| 12 | [ ] | `Example/getx_clean_default` | 1345 | ~5/11 · rank 5 | Already has a domain layer, GetX + sqflite. Missing `Either`, Failure; `Model extends Entity` |
| 13 | [ ] | `FullstackSchool/getx_todo_list` | 1413 | — | GetX, local storage |
| 14 | [ ] | `dbestech/flutter_to_do_app` | 1646 | — | GetX + sqflite + shared_preferences |

### Tier 4 — Large, Firebase

| # | Done | App | Lines | Deviation | Notes |
|---|---|---|---|---|---|
| 15 | [ ] | `FlutterGuys/spotify_clone` | 2715 | ~2.5/11 · rank 9 | Entity imports Firestore, domain imports data, 42 untyped `Either` |
| 16 | [ ] | `dbestech/education_app` | 4012 | ~8/11 · rank 1 | Separate Model from Entity, fix UI that casts to Model and calls Firebase (5 files), drop `dynamic userData` |
| 17 | [ ] | `dbestech/flutter_study_app` | 2742 | — | GetX + Firebase, no architecture yet |
| 18 | [ ] | `dbestech/ulearning_flutter_bloc_app` | 3720 | — | Bloc + Firebase + dio, no domain layer |
| 19 | [ ] | `FlutterGuys/ecommerce_clone` | 8374 | ~2.5/11 · rank 10 | 8/31 domain files import data/Firestore, 108 untyped `Either`, 21 `dynamic`/`params!`, layer-first → feature-first |
| 20 | [ ] | `FlutterGuys/ecommerce_clone_getx` | 8141 | ~2/11 · rank 11 | GetX version of #19 — do after #19. **Keeps GetX** in presentation (see Decisions); domain/data must match #19 |

## Deviation from the template

Scored on 2026-12-10 with grep (catches signals such as wrong-direction imports, `extends`, `dynamic`; does not judge the logic inside). Each criterion: met = 1, partly met = 0.5.

1. Feature-first (`lib/features/<f>/` or `lib/src/<f>/`)
2. Pure-Dart domain: no imports of `data/`, `presentation/`, Flutter, Firebase, dio…
3. Presentation does not import `data/` or infrastructure libraries
4. Repositories return a typed `Either` (no bare `Future<Either>`)
5. `ResultFuture` / `ResultVoid` typedefs
6. `UseCase<T, Params>` interface with required, typed Params (no `dynamic`, no `params!`)
7. Failure hierarchy + Equatable
8. Model separate from Entity + extension mapper (no `Model extends Entity`)
9. Equatable / `sealed` for Entity, Params, State
10. DI with `get_it`
11. Tests using mocks

Ranking (least → most deviating): `education_app` → `blog_app` → `weather_clean_architecture_tdd` → `movie_app` → `getx_clean_default` → `clean_architecture` → `clean_architecture_v2` → `netflix` → `spotify_clone` → `ecommerce_clone` → `ecommerce_clone_getx`.

Further research notes:

- **Connectivity check behind a proxy** (found in #7, 2026-12-14): `internet_connection_checker_plus` reports "offline" on the corporate network (its probe URLs time out or are blocked, and external DNS only resolves through the proxy). `bitcoin_ticker` therefore drops the `ConnectionChecker` pre-check: the data source maps `ClientException`/`SocketException`/`TimeoutException` to a `NetworkException`, which the repository turns into `NetworkFailure`. Consider the same for the other http apps.
- _(add here)_

## Not in scope (21 apps)

- **Udemy, UI only:** `i_am_rich` · `i_am_poor` · `xylophone` · `magic_8_ball` · `dicee` · `mi_card` · `destini` · `quizzler` · `bmi_calculator`
- **NetNinja:** `quotes` · `ninja_id` · `brew_crew` (declares Firebase but `lib/` is only 115 lines)
- **Other:** `twitter_clone` · `metatube` · `travo_app` · `sensor_demo` · `flutter_contest` · `flutter_video_player_app` · `getx_pattern_default` · `test_firebase_analytics`
- **Not Flutter apps:** `LearningDart/*`
- **Do not touch:** `GoogleCodeLabs/samples` (Google's sample code), `dbestech/resources` (copies of the author's code)

## Procedure per app

1. `fvm flutter analyze` + `fvm flutter test` before changing anything (record the baseline)
2. Fix according to the checklist in section 9 of the template
3. Re-run analyze + test, run the app once
4. Commit: `<Course/Author> <app> Refactor to clean architecture template`
5. Tick `[x]` in the **Done** column
