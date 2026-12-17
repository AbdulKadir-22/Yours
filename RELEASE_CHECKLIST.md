# Release Checklist

- [ ] `flutter clean` executed before release build
- [ ] `rg "com\.example\.diary" lib/ android/ ios/ pubspec.yaml` returns zero results
- [ ] `flutter analyze` passes with zero warnings
- [ ] `flutter test` passes all tests
- [ ] `version` bumped in `pubspec.yaml` (`1.0.0+1`)
- [ ] `android/key.properties` present and pointing to backed-up upload keystore
- [ ] `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` succeeds
- [ ] `build/symbols/` archived for this version
- [ ] Tested on a low-end device and a recent device (Android 8 through latest)
- [ ] Verified PIN lock, biometric unlock, `FLAG_SECURE` in recents, backup/restore, and erase-all
- [ ] Store screenshots, 512x512 icon, and 1024x500 feature graphic ready
- [ ] Public Privacy Policy URL live and linked in Play Console
