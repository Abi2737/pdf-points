import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../camps/account_status_badge.dart';
import '../person_lifts_sheet.dart';
import 'group_empty_state.dart';
import 'person_tile_row.dart';

class GroupStudentsRosterSection extends StatelessWidget {
  final CampBundle bundle;
  final SkiGroup? group;
  final List<Participant> groupStudents;
  final String selectedDay;
  final Map<String, int> dayPts;
  final List<LiftEvent> dayEvents;
  final AppLocalizations l10n;
  final VoidCallback onAddGroupPhoto;
  final VoidCallback onAddStudent;
  final ValueChanged<String> onCallPhone;

  const GroupStudentsRosterSection({
    super.key,
    required this.bundle,
    required this.group,
    required this.groupStudents,
    required this.selectedDay,
    required this.dayPts,
    required this.dayEvents,
    required this.l10n,
    required this.onAddGroupPhoto,
    required this.onAddStudent,
    required this.onCallPhone,
  });

  double _ronTotal(String personId) {
    return dayEvents
        .where((e) =>
            e.personId == personId && e.pricingMode == LiftPricingMode.directRon)
        .fold<double>(0, (sum, e) => sum + e.directCostRon);
  }

  @override
  Widget build(BuildContext context) {
    final camp = bundle.camp;
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final border = AppTheme.subtleBorder(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.groupStudentsHeader(groupStudents.length),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ),
            if (group != null &&
                !camp.isLocked &&
                (group!.photoUrl == null || group!.photoUrl!.isEmpty))
              IconButton(
                tooltip: l10n.groupPhotoLabel,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.add_a_photo_outlined,
                  size: 19,
                  color: primary,
                ),
                onPressed: onAddGroupPhoto,
              ),
            if (group != null && !camp.isLocked)
              TextButton.icon(
                key: const Key('open_add_student_btn'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: primary,
                ),
                onPressed: onAddStudent,
                icon: const Icon(Icons.person_add_outlined, size: 17),
                label: Text(
                  l10n.addStudentShortBtn,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (groupStudents.isEmpty)
          EmptyGroupStudentsCard(l10n: l10n)
        else
          Container(
            decoration: AppTheme.cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(groupStudents.length, (idx) {
                final st = groupStudents[idx];
                final cat = st.effectiveCategory(camp.pricingCategory);
                final subParts = <String>[
                  if (st.phone != null && st.phone!.trim().isNotEmpty)
                    st.phone!.trim(),
                  if (st.addedByInstructor) l10n.addedByInstructorBadge,
                  if (st.comment != null && st.comment!.trim().isNotEmpty)
                    st.comment!.trim(),
                ];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (idx > 0) Divider(height: 1, color: border),
                    PersonTileRow(
                      person: st,
                      subtitle:
                          subParts.isNotEmpty ? subParts.join(' · ') : null,
                      categoryBadge: cat == PricingCategory.child ? 'C' : 'A',
                      pointsToday: dayPts[st.id] ?? 0,
                      ronToday: _ronTotal(st.id),
                      ptsUnit: l10n.ptsUnit,
                      onCall: st.phone != null && st.phone!.trim().isNotEmpty
                          ? () => onCallPhone(st.phone!)
                          : null,
                      onTap: () => PersonLiftsSheet.show(
                        context: context,
                        bundle: bundle,
                        person: st,
                        day: selectedDay,
                        canRemoveFromGroup: true,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }
}

class GroupGuestsRosterSection extends ConsumerWidget {
  final CampBundle bundle;
  final AppUser currentUser;
  final List<Participant> guestsToday;
  final String selectedDay;
  final Map<String, int> dayPts;
  final List<LiftEvent> dayEvents;
  final AppLocalizations l10n;

  const GroupGuestsRosterSection({
    super.key,
    required this.bundle,
    required this.currentUser,
    required this.guestsToday,
    required this.selectedDay,
    required this.dayPts,
    required this.dayEvents,
    required this.l10n,
  });

  double _ronTotal(String personId) {
    return dayEvents
        .where((e) =>
            e.personId == personId && e.pricingMode == LiftPricingMode.directRon)
        .fold<double>(0, (sum, e) => sum + e.directCostRon);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final border = AppTheme.subtleBorder(context);
    final usersMap =
        ref.watch(allUsersMapProvider).valueOrNull ?? const <String, AppUser>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.guestsTransferredTodayHeader(guestsToday.length),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: AppTheme.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List.generate(guestsToday.length, (idx) {
              final g = guestsToday[idx];
              final cat = g.effectiveCategory(bundle.camp.pricingCategory);
              final linkedUser =
                  g.isInstructor ? usersMap[g.linkedUserId ?? g.id] : null;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (idx > 0) Divider(height: 1, color: border),
                  PersonTileRow(
                    person: g,
                    subtitle:
                        '${l10n.guestBadge}${g.currentGroupName != null ? ' · ${g.currentGroupName}' : ''}',
                    categoryBadge: cat == PricingCategory.child ? 'C' : 'A',
                    pointsToday: dayPts[g.id] ?? 0,
                    ronToday: _ronTotal(g.id),
                    ptsUnit: l10n.ptsUnit,
                    statusBadge: linkedUser != null &&
                            (!linkedUser.active || linkedUser.blocked)
                        ? AccountStatusWarningButton(
                            linkedUser: linkedUser,
                            currentActor: currentUser,
                            fallbackName: g.fullName,
                          )
                        : null,
                    onTap: () => PersonLiftsSheet.show(
                      context: context,
                      bundle: bundle,
                      person: g,
                      day: selectedDay,
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}
