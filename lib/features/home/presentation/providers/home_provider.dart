import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../domain/get_home_stats_use_case.dart';
import '../../domain/home_stats.dart';

final getHomeStatsUseCaseProvider = Provider<GetHomeStatsUseCase>((ref) {
  return GetHomeStatsUseCase(
    entriesRepository: ref.watch(entriesRepositoryProvider),
    charactersRepository: ref.watch(charactersRepositoryProvider),
  );
});

final homeStatsProvider = FutureProvider<HomeStats>((ref) async {
  // Recompute whenever entries or characters change.
  ref.watch(entriesProvider);
  ref.watch(charactersProvider);
  return ref.read(getHomeStatsUseCaseProvider).call();
});

