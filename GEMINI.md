---
description: Reguli de workflow Git pentru repository-ul PdF Points
---

# PdF Points — Workspace Rules

## Git Commit & Push după modificări de cod
- După orice modificare de cod finalizată și verificată (teste / build / analyze trecute), fă automat `git add`, `git commit` (cu mesaj clar, tip Conventional Commits, ex. `feat(mobile): ...`, `fix(mobile): ...`) și `git push` pe branch-ul curent, fără să mai întrebi utilizatorul.
- Excepții: nu face commit/push dacă utilizatorul a cerut explicit să nu faci asta, dacă testele/build-ul pică, sau dacă modificările conțin fișiere temporare/secrete.

## Branch activ de dezvoltare
- Dezvoltarea activă a aplicației v2 se face pe branch-ul `v2` (nu `main`). Dacă mediul pornește pe `main`, verifică și treci pe `origin/v2` înainte de a inspecta sau modifica codul, cu excepția cazului în care utilizatorul cere explicit alt branch.
