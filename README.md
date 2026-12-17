# Yours

A private, single-user, fully offline personal journal for Android.

## Architecture

```
lib/
├── app/          # Theme, Riverpod providers, go_router
├── core/         # Drift + SQLCipher DB, Argon2id PIN, WebP image pipeline, logger, widgets
├── features/     # Onboarding, Lock, Home, Entry Editor, Characters, Search, Gallery, Settings
└── l10n/         # Localization ARB files (gen-l10n)
```

## Setup

```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## Signing & Release Build

1. Generate an upload keystore (once, back it up securely):
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (git-ignored):
   ```properties
   storePassword=<your-store-password>
   keyPassword=<your-key-password>
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```
3. Build the Play Store App Bundle with obfuscation and split debug symbols:
   ```bash
   flutter clean
   flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
   ```
   Or split APKs for sideloading:
   ```bash
   flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
   ```
   Archive `build/symbols/` for every released version.

## Tests

```bash
flutter analyze
flutter test
```

## Renaming the App

- Display name: `AppConstants.appName` in `lib/core/constants/app_constants.dart`, `android/app/src/main/res/values/strings.xml`, and `ios/Runner/Info.plist`.
- Package ID: `in.ariont.yours` in `android/app/build.gradle.kts`, `MainActivity.kt`, and `ios/Runner.xcodeproj/project.pbxproj`.
