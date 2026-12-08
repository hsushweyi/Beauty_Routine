# skincare_routine_app

Offline-First Skincare Routine Timer & Logger Flutter client (`v1.2.0`).

For full project documentation (including the FastAPI backend and API reference), see the root [README.md](../README.md).

## Features

- **Routine Management**: Morning, Evening, and Custom routines with step durations (`10s–30m`), starter templates, and reminder scheduling.
- **Active Timer**: Guided step-by-step countdown with wakelock, TTS, audio/vibration cues, and crash recovery.
- **Ingredient Conflict Detection**: Built-in rule matrix checking for incompatible actives (e.g., Retinol, AHA/BHA, Vitamin C, Benzoyl Peroxide, Copper Peptides).
- **Product Shelf & PAO Tracking**: Tracks opened dates and Period After Opening (`pao_months`) with expiry alerts.
- **Progress & Security**: Completion calendar, streaks, AES-256-CBC encrypted progress photos, before/after comparison slider, 4-digit PIN & biometric app lock, and CSV/PDF export.
- **Optional Cloud Sync**: `SharedPreferences` local storage with Last-Write-Wins sync via `Dio` to the FastAPI backend.

## Architecture

- **State Management**: `flutter_bloc` (`RoutineBloc`, `TimerBloc`, `ShelfBloc`, `ProgressBloc`, `SettingsCubit`)
- **Repositories**: `RoutineRepository`, `ProductRepository`, `LogRepository`, `SyncRepository`
- **Services**: `LocalStorageService`, `FileStorageService`, `SecurityService`, `NotificationService`, `ExportService`, `SyncApiService`, `TimerFeedbackService`

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
