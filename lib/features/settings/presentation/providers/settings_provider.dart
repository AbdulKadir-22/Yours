import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/providers.dart';

class AppLockNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    return ref.watch(settingsRepositoryProvider).isAppLockEnabled();
  }

  Future<void> toggle(bool enabled) async {
    state = AsyncData(enabled);
    await ref.read(settingsRepositoryProvider).setAppLockEnabled(enabled);
  }
}

final appLockProvider = AsyncNotifierProvider<AppLockNotifier, bool>(
  AppLockNotifier.new,
);

final packageInfoProvider = FutureProvider<PackageInfo>((ref) async {
  return PackageInfo.fromPlatform();
});

