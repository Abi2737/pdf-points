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
6. **Unified UI Primitives & Android Native Guardrails**:
   - Use `AppSnackBar.instance` from `flutter_core_ui` (never `ScaffoldMessenger.of(...)`).
   - Dispose modal/dialog `TextEditingController`s after exit animations (via `ModalDisposeScope` or `addPostFrameCallback`).
   - Keep Android `MainActivity` extending `FlutterFragmentActivity` with `USE_BIOMETRIC` and avoid duplicate `.gradle`/`.gradle.kts` files (enforced by `check_architecture.dart`).

See `apps/mobile/GEMINI.md` for folder layout and conventions.

## UI & Visual Verification Protocol (2-Layer Hybrid)
1. **Layer 1 — Fast Automated UI Matrix & Local Snapshots (every UI edit, CI-safe)**:
   - Maintain `test/ui/ui_layout_matrix_test.dart` covering small phone (`360×780`), edge-to-edge standard phone (`412×915` with bottom system inset), large text (`1.3x`), Light & Dark themes, RO & EN locales, FAB-above-dock geometry, SnackBar-above-FAB clearance, and modals with open keyboard.
   - To visually inspect screens/modals locally as PNGs (gitignored under `test/_visual_snapshots/`):
     ```bash
     cd apps/mobile && flutter test test/ui/ui_layout_matrix_test.dart --dart-define=SAVE_UI_SNAPSHOTS=true
     ```
     Then visually inspect the generated PNGs before finishing.
2. **Layer 2 — Real Emulator / Simulator Verification (major UI features or on user request)**:
   - Reuse any already-booted device/emulator, or launch `Pixel_9_API_35` (Android API 35 edge-to-edge), run in Demo mode, capture real screenshots (`adb exec-out screencap -p`), and inspect them visually.

## Mandatory Verification Gate Before Commit
```bash
cd apps/mobile && dart run tool/check_architecture.dart && flutter analyze --no-fatal-infos && flutter test
```

## Git Commit & Push
- After verified changes pass all checks above, automatically run `git add`, `git commit` (Conventional Commits: `feat(mobile): ...`, `fix(mobile): ...`, `refactor(mobile): ...`), and `git push` on the current branch unless the user asks not to, checks fail, or temporary/secret files are present.
