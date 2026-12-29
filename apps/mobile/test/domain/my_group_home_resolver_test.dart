import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/domain/logic/my_group_home_resolver.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

Camp _camp(
  String id,
  String name,
  List<String> skiDays, {
  CampStatus status = CampStatus.active,
}) {
  return Camp(
    id: id,
    campCode: id,
    name: name,
    campType: CampType.adultSki,
    joinCode: 'code-$id',
    skiDays: skiDays,
    status: status,
  );
}

SkiGroup _group(String id, String name, String instructorUid) {
  return SkiGroup(
    id: id,
    name: name,
    instructorUid: instructorUid,
    instructorName: 'Instructor $instructorUid',
    createdAt: '2026-12-29T08:00:00Z',
  );
}

void main() {
  final now = DateTime(2026, 12, 29, 12, 0);
  final liveDays = ['2026-12-28', '2026-12-29', '2026-12-30', '2026-12-31'];
  final upcomingEarly = ['2027-01-10', '2027-01-11', '2027-01-12'];
  final upcomingLate = ['2027-02-15', '2027-02-16', '2027-02-17'];
  final pastDays = ['2026-12-01', '2026-12-02', '2026-12-03'];

  group('MyGroupHomeResolver', () {
    test('returns openGroup when user already owns a group in 1 LIVE camp', () {
      final c1 = _camp('c1', 'Live Camp', liveDays);
      final res = MyGroupHomeResolver.resolve(
        camps: [c1],
        groupsByCampId: {
          'c1': [_group('g1', 'Grupa Abi', 'u1')],
        },
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.openGroup);
      expect(res.myLiveGroups.length, 1);
      expect(res.myLiveGroups.first.camp.id, 'c1');
      expect(res.myLiveGroups.first.group.id, 'g1');
    });

    test('returns pickGroup when user owns groups in 2+ LIVE camps', () {
      final c1 = _camp('c1', 'Live Adults', liveDays);
      final c2 = _camp('c2', 'Live Kids', liveDays);
      final res = MyGroupHomeResolver.resolve(
        camps: [c1, c2],
        groupsByCampId: {
          'c1': [_group('g1', 'Avansați', 'u1')],
          'c2': [_group('g2', 'Copii', 'u1')],
        },
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.pickGroup);
      expect(res.myLiveGroups.map((e) => e.camp.id).toList(), ['c1', 'c2']);
    });

    test('returns createGroup with defaultCamp preselected when exactly 1 LIVE camp has no group', () {
      final c1 = _camp('c1', 'Live Camp', liveDays);
      final cUp = _camp('c2', 'Future Camp', upcomingEarly);
      final res = MyGroupHomeResolver.resolve(
        camps: [c1, cUp],
        groupsByCampId: {
          'c1': [_group('g-other', 'Elena', 'u-other')],
        },
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.createGroup);
      expect(res.creatableLiveCamps.map((c) => c.id).toList(), ['c1']);
      expect(res.defaultCamp?.id, 'c1');
    });

    test('returns createGroup with null defaultCamp when 2+ LIVE camps have no group', () {
      final c1 = _camp('c1', 'Live 1', liveDays);
      final c2 = _camp('c2', 'Live 2', liveDays);
      final res = MyGroupHomeResolver.resolve(
        camps: [c1, c2],
        groupsByCampId: const {'c1': [], 'c2': []},
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.createGroup);
      expect(res.creatableLiveCamps.length, 2);
      expect(res.defaultCamp, isNull);
    });

    test('returns noLiveCamp with earliest upcoming camp when no camp is LIVE', () {
      final cPast = _camp('p1', 'Past', pastDays);
      final cLate = _camp('u2', 'Late Feb', upcomingLate);
      final cEarly = _camp('u1', 'Early Jan', upcomingEarly);
      final res = MyGroupHomeResolver.resolve(
        camps: [cPast, cLate, cEarly],
        groupsByCampId: const {},
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.noLiveCamp);
      expect(res.nextUpcomingCamp?.id, 'u1');
    });

    test('excludes locked LIVE camps from creatableLiveCamps', () {
      final locked = _camp('c1', 'Locked Live', liveDays, status: CampStatus.locked);
      final res = MyGroupHomeResolver.resolve(
        camps: [locked],
        groupsByCampId: const {'c1': []},
        userUid: 'u1',
        now: now,
      );
      expect(res.kind, MyGroupHomeKind.noLiveCamp);
      expect(res.creatableLiveCamps, isEmpty);
    });
  });
}
