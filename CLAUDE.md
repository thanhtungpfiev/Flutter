# CLAUDE.md

> English · [Tiếng Việt](CLAUDE_vi.md)

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A personal learning monorepo: many **independent** Flutter/Dart projects, each following a course or tutorial. There is no root workspace, no shared package, and no CI. Work is always scoped to a single project directory.

Layout: `Learning/<LearningFlutter|LearningDart>/<Course or Author>/<project>/`. Course folders include `FlutterGuys`, `dbestech`, `RivaanRanawat`, `NetNinja`, `200Lab`, `FullstackSchool`, `Spellthorn`, `Udemy/...`, `GoogleCodeLabs`, `Example`. One non-Flutter project exists: `Learning/LearningFlutter/dbestech/dbestech_ecomly/dbestech_ecomly_server` (Node/Express + MongoDB backend for the ecomly app).

`dbestech/resources/education_app_code_along-*` are copies of the course author's reference code — read them for comparison, don't edit them.

Repo-level docs live in `docs/`: `flutter-clean-architecture-template.md` (the target architecture for every app) and `clean-architecture-migration-plan.md` (ordered checklist of apps to refactor, with deviation scores), and `app-template/` (copy-ready workflow docs and Claude Code setup for a new app; start at its `README.md`).

## Commands

`flutter` is **not** on PATH in this environment; Flutter is managed by FVM (`fvm` is on PATH, default SDK 3.27.4). Projects declare different Dart SDK constraints in `pubspec.yaml` (e.g. `blog_app` needs `sdk: ^3.10.0`, newer than the FVM default), so check the constraint before running and pick a matching version with `fvm use <version>` / `fvm flutter ...` if needed. No project has a committed `.fvmrc`.

Run everything from inside the project directory.

Node server (`dbestech_ecomly_server`): `npm install` then `npm start` (nodemon `app.js`). Needs a `.env` based on `.env.example`; see `setup-local-mongodb.md` for the local MongoDB setup. No tests.

Testing: most projects only have the default `widget_test.dart`. Real test suites exist in `FlutterGuys/weather_clean_architecture_tdd` (mockito + bloc_test, tests mirror `lib/` layers) and `FlutterGuys/movie_app`.

## Conventions

- Commit messages: `<Course/Author> <app> <topic of the lesson>`, e.g. `Ranwat blog app Flutter Local Storage | Hive`, `Flutter_Guys ecommerce Improve log`, `dbestech ecomly server checkout`. One commit per lesson/step.
- Repo-level Markdown docs (`README`, `CLAUDE`, everything in `docs/`) exist in two languages: `X.md` is English, `X_vi.md` is Vietnamese, each with a language-switch line under the title. Any edit to one must be applied to the other in the same commit. Per-project READMEs from `flutter create` or course authors are not translated. Exception: in `docs/app-template/` only the guide (`README.md`, `README_vi.md`) is bilingual; the files to copy are Vietnamese only.
