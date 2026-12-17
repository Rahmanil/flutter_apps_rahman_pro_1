# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

OrienQuest: a gamified learning app for the Orientalism course (QNR 2043, Units 1–15). It has 5 tabs (Play Game, Note, Mission, Sharing, Profile), and everything runs offline with no backend.

- `lib/main.dart` loads prefs and content, then RootGate switches login → character select → `MainShell`.
- `lib/state/app_state.dart` (`AppState`, a ChangeNotifier) holds all progress: XP, hearts, streak, unit stars and unlocks, missions, posts and badges. It is saved as one JSON blob in SharedPreferences (`orienquest_state_v1`) with a 250 ms debounced save, and reaches widgets through the `AppScope` InheritedNotifier (`lib/state/app_scope.dart`). Its constructor takes an optional `clock` for tests.
- Content is generated, not hand-written. `assets/data/questions.json` and `assets/data/notes.json` come from `tool/build_content.dart` (run it with pdftotext output, as shown in its header), using the PDFs in `lib/NOTES/` and `lib/QUESTIONS UNTUK GAME ORIENTALIS pdf/`. `assets/data/topic_notes.json` (the slide decks) comes from `tool/build_topic_notes.dart` (from a hand-checked `notes_data.js` that is not in the repo). Regenerate instead of editing the JSON by hand.
- Note that `Character` (enum) overrides `name` with a display name, so don't use `asNameMap()` with it.
- Audio is device text-to-speech through `lib/services/narrator.dart` (flutter_tts).
- Windows desktop builds need Developer Mode (plugin symlinks).

## Commands

```sh
flutter pub get                                   # install dependencies
flutter run                                       # run on default device (add -d windows / -d chrome / -d <id>)
flutter analyze                                   # lint (flutter_lints, see analysis_options.yaml)
flutter test                                      # all tests
flutter test test/widget_test.dart                # single file
flutter test --plain-name "progress survives a restart"  # single test by name
flutter build apk                                 # or: build web / windows / ios
```

## Conventions specific to this codebase

- **Material imports come from the `material_ui` package**, not the SDK: use `import 'package:material_ui/material_ui.dart';` (as all of `lib/` and `test/` do) instead of `package:flutter/material.dart`.
- The Dart SDK constraint is `^3.14.3`, and the code uses **dot-shorthand syntax** (for example `colorScheme: .fromSeed(...)` and `mainAxisAlignment: .center`). This is valid; don't "fix" it to fully qualified names.
- `analysis_options.yaml` excludes the platform folders (`android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`) and `build/` from analysis.
- `publish_to: 'none'`: this is a private app, not a pub.dev package.
