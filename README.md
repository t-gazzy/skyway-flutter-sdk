# flutter-sdk

Flutter development workspace scaffolded for macOS.

## Prerequisites

- Flutter SDK (installed via Homebrew cask in this environment)
- Xcode (for iOS/macOS)
- Android Studio + Android SDK (for Android)
- Chrome (for Web target)

## Verify environment

```bash
flutter --version
flutter doctor -v
```

Current status in this machine:

- Flutter: installed
- Xcode/CocoaPods: installed
- Android SDK: not installed yet
- Chrome: not installed yet

## Run the app

```bash
flutter pub get
flutter run
```

## Run tests

```bash
flutter test
```

## VS Code setup

Workspace includes:

- `.vscode/extensions.json` (Flutter/Dart extension recommendations)
- `.vscode/launch.json` (debug/profile/release launch configs)
- `.vscode/settings.json` (basic editor and Dart settings)