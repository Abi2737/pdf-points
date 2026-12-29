import '../models/camp_models.dart';
import 'camp_logic.dart';

/// What the "My Group" tab should show when no camp is currently active.
enum MyGroupHomeKind {
  /// Exactly one LIVE camp contains the instructor's group -> open it automatically.
  openGroup,

  /// The instructor has groups in 2+ LIVE camps -> let them pick one.
  pickGroup,

  /// LIVE camp(s) exist but the instructor has no group there -> offer creation.
  createGroup,

  /// No LIVE camp (only upcoming / past) -> point to the Camps tab.
  noLiveCamp,
}

/// A LIVE camp paired with the instructor's own group inside it.
class CampGroupEntry {
  final Camp camp;
  final SkiGroup group;

  const CampGroupEntry({required this.camp, required this.group});
}

class MyGroupHomeState {
  final MyGroupHomeKind kind;

  /// LIVE camps where the instructor already owns a group (max 1 group per camp).
  final List<CampGroupEntry> myLiveGroups;

  /// LIVE, editable camps where the instructor has NO group yet.
  final List<Camp> creatableLiveCamps;

  /// Camp preselected in the create-group camp step (only when exactly one is eligible).
  final Camp? defaultCamp;

  /// Earliest upcoming camp (shown as info when nothing is LIVE).
  final Camp? nextUpcomingCamp;

  const MyGroupHomeState({
    required this.kind,
    this.myLiveGroups = const [],
    this.creatableLiveCamps = const [],
    this.defaultCamp,
    this.nextUpcomingCamp,
  });
}

/// Pure decision logic for the "My Group" tab when no camp is active.
///
/// Rules (one group per instructor per camp):
/// - Group creation from this tab is offered ONLY for LIVE camps; groups for
///   upcoming camps are created from the Camps tab when opening that camp.
/// - If the instructor already owns a group in a LIVE camp, show that group.
class MyGroupHomeResolver {
  const MyGroupHomeResolver._();

  /// Returns the instructor's group in [groups], if any.
  static SkiGroup? findMyGroup(List<SkiGroup> groups, String userUid) {
    for (final g in groups) {
      if (g.instructorUid == userUid) return g;
    }
    return null;
  }

  static MyGroupHomeState resolve({
    required List<Camp> camps,
    required Map<String, List<SkiGroup>> groupsByCampId,
    required String userUid,
    DateTime? now,
  }) {
    final live = camps
        .where(
          (c) => CampLogic.classifyCampTime(c, now: now) == CampTimeState.live,
        )
        .toList();

    final myLiveGroups = <CampGroupEntry>[];
    final creatable = <Camp>[];
    for (final camp in live) {
      final mine = findMyGroup(groupsByCampId[camp.id] ?? const [], userUid);
      if (mine != null) {
        myLiveGroups.add(CampGroupEntry(camp: camp, group: mine));
      } else if (!camp.isLocked) {
        creatable.add(camp);
      }
    }

    if (myLiveGroups.length == 1) {
      return MyGroupHomeState(
        kind: MyGroupHomeKind.openGroup,
        myLiveGroups: myLiveGroups,
        creatableLiveCamps: creatable,
      );
    }
    if (myLiveGroups.length > 1) {
      return MyGroupHomeState(
        kind: MyGroupHomeKind.pickGroup,
        myLiveGroups: myLiveGroups,
        creatableLiveCamps: creatable,
      );
    }
    if (creatable.isNotEmpty) {
      return MyGroupHomeState(
        kind: MyGroupHomeKind.createGroup,
        creatableLiveCamps: creatable,
        defaultCamp: creatable.length == 1 ? creatable.first : null,
      );
    }
    return MyGroupHomeState(
      kind: MyGroupHomeKind.noLiveCamp,
      nextUpcomingCamp: _nextUpcoming(camps, now),
    );
  }

  static Camp? _nextUpcoming(List<Camp> camps, DateTime? now) {
    final upcoming = camps
        .where(
          (c) =>
              CampLogic.classifyCampTime(c, now: now) ==
                  CampTimeState.upcoming &&
              c.skiDays.isNotEmpty,
        )
        .toList();
    if (upcoming.isEmpty) return null;
    String firstDay(Camp c) => ([...c.skiDays]..sort()).first;
    upcoming.sort((a, b) => firstDay(a).compareTo(firstDay(b)));
    return upcoming.first;
  }
}
