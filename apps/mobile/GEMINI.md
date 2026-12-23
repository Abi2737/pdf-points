# `apps/mobile` — Ghid Arhitectural pentru Dezvoltare Modulară

## Structura standard a folderelor (`lib/`)
```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── auth/                # Biometric controller & platform helpers
│   ├── constants/           # Constante aplicație (ex. Poiana Brașov)
│   ├── l10n/                # AppLang enum + formatters localizate (WhatsApp, date, etc.)
│   ├── providers/           # Provideri globali subțiri (auth, theme, lang, repositories, camp streams)
│   ├── router/              # GoRouter + widgets/ (shell dock, empty states)
│   ├── services/            # Servicii cross-cutting (lift preferences, tracking services)
│   ├── theme/               # AppTheme, tokens, decorații
│   ├── ui/                  # Primitive UI reutilizabile (AppModal, AlpineDropdownField, Avatar)
│   ├── utils/               # Helperi platformă (GPX web/io)
│   └── validation/          # Validatori puri (returnează coduri/chei de eroare, traduse în UI via l10n)
├── domain/                  # PURE DART ONLY (0 Flutter, 0 dart:ui, 0 Firebase, 0 core/l10n)
│   ├── logic/               # Calcule pure, GPX geometry/trim, Excel parsing
│   ├── models/              # Modele Freezed + JSON
│   └── repositories/        # Interfețe mici pe domeniu (Auth, UserAdmin, Camp, GroupLift, TrackingAlert)
├── data/
│   ├── demo/                # Implementări Demo offline împărțite pe domeniu + store comun
│   └── firebase/            # Implementări Firebase împărțite pe domeniu + doc/storage helpers
└── features/
    └── <feature>/           # auth, camps, group, map, settings
        ├── <name>_screen.dart   # Doar orchestrare + compoziție (<= 400 linii)
        ├── controllers/         # State / Notifiers locali ai feature-ului
        ├── sheets/              # Fiecare bottom sheet / modal în propriul fișier
        └── widgets/             # Carduri, secțiuni, badge-uri, liste (<= 400 linii)
```

## Reguli practice când adaugi o funcționalitate nouă
1. **Un modal / sheet = un fișier dedicat** în `features/<feature>/sheets/`.
2. **O secțiune vizuală complexă = un `StatelessWidget` / `ConsumerWidget`** în `features/<feature>/widgets/`, nu o metodă `_build...` de 200 de linii în ecran.
3. **Orice text vizibil utilizatorului** intră în `lib/l10n/app_ro.arb` + `lib/l10n/app_en.arb`, apoi rulezi `flutter gen-l10n`.
4. **Orice operație de date nouă** se adaugă în interfața repository-ului potrivit din `domain/repositories/` și în ambele implementări (`data/firebase/` și `data/demo/`).
5. **Verifică întotdeauna**:
   ```bash
   dart run tool/check_architecture.dart && flutter analyze --no-fatal-infos && flutter test
   ```
