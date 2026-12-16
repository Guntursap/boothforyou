# BoothForYou

Photo booth app (Flutter): pick a template, fill the slots, dress it with
seasonal skins, grade with LUT filters, export a strip.

- 100+ bundled templates + 93 skins + 20 LUT filters (bundled catalogue, no remote overlay)
- Editor: Foto / Layout / Bingkai / Filter / Atur / Teks panels
- Export presets: Medsos (1440px JPG), full-res, strip/photo print (300dpi)
- 15 locales (default `id`), dark + light theme
- State: Riverpod 3 + GoRouter (`/splash → /language → /welcome → /home`)

Agent docs: `AGENTS.md` (aturan kerja), `docs/ARCHITECTURE.md` (alur data),
`docs/DESIGN_SYSTEM.md` (UI), `docs/DEPLOY.md` (rilis APK + update Android).

## Setup

```sh
flutter pub get
cp .env.example .env   # fill in; optional — every key has a code default
flutter run
```

`.env` ships inside the binary: public/client keys only, never secrets.
It is git-ignored; never commit it.

## Checks

```sh
flutter analyze lib test   # must be clean
flutter test               # unit + widget suites, incl. boot smoke test
```

## Map

- `AGENTS.md` — source of truth for AI agents (commands, architecture,
  conventions, reusability contract). Read it first.
- `docs/DESIGN_SYSTEM.md` — theme tokens + component API.
- `docs/DEPLOY.md` — rilis APK + self-update Android via GitHub Releases.
- `docs/REUSE_AUDIT.md` — per-component reuse status.
- `lib/core/image/` — image services (`ImageLoader`, `PhotoSource`,
  `PhotoImageCache`, `PhotoCapture`, `photo_import`).
- `lib/components/` — reusable UI (`EmptyState`, `ProjectTile`,
  `ProjectMenu`).
- `lib/features/editor/` — `EditorController` + `panels/` + thin page.

## CI

GitHub Actions runs `flutter analyze` + `flutter test` on every push
and pull request (`.github/workflows/ci.yml`).
