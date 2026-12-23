# PdF Points — AI Agent Engineering Rules

> This file mirrors `GEMINI.md` so any AI coding agent (Antigravity, Claude Code, Codex, Cursor, etc.) follows the exact same architecture, modularity, and Git workflow rules.

## Active Development Branch
- Active v2 development happens on branch `v2` (not `main`). Switch to `origin/v2` before inspecting or modifying code unless explicitly told otherwise.

## Clean & Modular Architecture — `apps/mobile` (MANDATORY)
Every new or modified file in `apps/mobile` MUST pass `dart run tool/check_architecture.dart` (also enforced in CI):

1. **Max 400 lines per non-generated `.dart` file** under `apps/mobile/lib/`.
   - Never append new modals, dialogs, complex sections, or helper widgets into an existing screen file. Place them in `widgets/`, `sheets/`, or `controllers/`.
2. **Strict Clean Architecture Boundaries**:
   - `lib/domain/` — **Pure Dart only**: never import `package:flutter/`, `dart:ui`, Firebase/Firestore, `data/`, `features/`, or `core/l10n/`.
   - `lib/data/` — only layer allowed to import Firebase/Firestore SDKs or Demo persistence. Split repositories by domain (`AuthRepository`, `UserAdminRepository`, `CampRepository`, `GroupLiftRepository`, `TrackingAlertRepository`).
   - `lib/features/<feature>/` — thin screen orchestrators + `widgets/`, `sheets/`, `controllers/`. Never import `data/` or Firebase directly; depend only on domain abstractions via Riverpod providers.
   - `lib/core/` — shared infrastructure (theme, router, l10n, validators, reusable UI primitives, platform services).
3. **Granular Riverpod & Firestore Streams**:
   - Watch per-subcollection `StreamProvider.family` providers (with `onError` forwarding) rather than rebuilding unrelated screens on high-frequency GPS/location updates.
   - Reuse the same `family` provider for active camp views so Firestore listeners are never duplicated.
4. **Single Localization System (RO/EN)**:
   - Use `l10nProvider` (`AppLocalizations` from `lib/l10n/app_ro.arb` & `lib/l10n/app_en.arb`) exclusively.
   - Never use deprecated `AppStrings`/`stringsProvider` or hardcoded `isRo` / `AppLang` branches in UI or validators.
5. **Modular Tests**:
   - Keep tests organized per feature/module under `apps/mobile/test/` instead of growing a single monolithic test file.

See `apps/mobile/GEMINI.md` for folder layout and conventions.

## Mandatory Verification Gate Before Commit
```bash
cd apps/mobile && dart run tool/check_architecture.dart && flutter analyze --no-fatal-infos && flutter test
```

## Git Commit & Push
- After verified changes pass all checks above, automatically run `git add`, `git commit` (Conventional Commits: `feat(mobile): ...`, `fix(mobile): ...`, `refactor(mobile): ...`), and `git push` on the current branch unless the user asks not to, checks fail, or temporary/secret files are present.
