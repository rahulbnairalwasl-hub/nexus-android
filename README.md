# NEXUS — The Intelligent Field Diary (Flutter)

This workspace contains the Flutter/Dart source for **NEXUS**: an offline-first, customizable field diary + personal CRM with optional Gemini AI.

## Run

1. Install Flutter (stable) and Android Studio / SDK.
2. From the project root:

```bash
flutter pub get
flutter run
```

## Gemini API

Gemini is optional. To enable it, run with:

```bash
flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY_HERE
```

If the key is missing, the app uses graceful local fallbacks.

## Notes

- Offline-first storage uses Hive boxes (JSON maps).
- Notifications use `flutter_local_notifications` with timezone scheduling and basic actions.
- `android/app/src/main/AndroidManifest.xml` includes required permissions for notifications, camera, microphone, and location.

