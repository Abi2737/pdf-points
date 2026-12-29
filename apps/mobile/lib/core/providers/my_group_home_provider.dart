import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/camp_logic.dart';
import '../../domain/logic/my_group_home_resolver.dart';
import '../../domain/models/camp_models.dart';
import 'app_providers.dart';

/// Decides what "My Group" shows when no camp is active, reusing the shared
/// per-camp [campGroupsProvider] listeners (only for LIVE camps).
final myGroupHomeProvider = Provider<AsyncValue<MyGroupHomeState>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final campsAsync = ref.watch(enrolledCampsProvider);
  if (user == null || (!campsAsync.hasValue && !campsAsync.hasError)) {
    return const AsyncLoading();
  }
  final camps = campsAsync.valueOrNull ?? const <Camp>[];

  final groupsByCampId = <String, List<SkiGroup>>{};
  for (final camp in camps) {
    if (CampLogic.classifyCampTime(camp) != CampTimeState.live) continue;
    final groupsAsync = ref.watch(campGroupsProvider(camp.id));
    if (!groupsAsync.hasValue && !groupsAsync.hasError) {
      return const AsyncLoading();
    }
    groupsByCampId[camp.id] = groupsAsync.valueOrNull ?? const [];
  }

  return AsyncData(
    MyGroupHomeResolver.resolve(
      camps: camps,
      groupsByCampId: groupsByCampId,
      userUid: user.uid,
    ),
  );
});
