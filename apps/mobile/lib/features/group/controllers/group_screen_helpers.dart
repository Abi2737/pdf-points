import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../domain/repositories/camp_repository.dart';

Participant resolveGroupInstructor(CampBundle bundle, AppUser user) {
  for (final p in bundle.participants) {
    if (p.isInstructor && (p.linkedUserId == user.uid || p.id == user.uid)) {
      return p;
    }
  }
  for (final p in bundle.participants) {
    if (p.isInstructor) return p;
  }
  return Participant(
    id: user.uid,
    firstName: user.firstName,
    lastName: user.lastName,
    phone: user.phone,
    email: user.email,
    isInstructor: true,
    linkedUserId: user.uid,
  );
}

SkiGroup? resolveInstructorGroup(
  CampBundle bundle,
  AppUser user,
  Participant instructor,
) {
  for (final g in bundle.groups) {
    if (g.instructorUid == user.uid) return g;
  }
  if (instructor.currentGroupId != null) {
    for (final g in bundle.groups) {
      if (g.id == instructor.currentGroupId) return g;
    }
  }
  return null;
}

List<Participant> resolveGuestsToday({
  required CampBundle bundle,
  required AppUser user,
  required Participant instructor,
  required List<Participant> groupStudents,
  required List<LiftEvent> dayEvents,
}) {
  final groupStudentIds = groupStudents.map((e) => e.id).toSet();
  final guestIdsToday = <String>{};
  for (final ev in dayEvents) {
    if ((ev.isGuestLift ||
            (!ev.personIsInstructor &&
                !groupStudentIds.contains(ev.personId))) &&
        (ev.recordedByUid == user.uid || ev.recordedByUid == instructor.id)) {
      guestIdsToday.add(ev.personId);
    }
  }
  final peopleById = {for (final p in bundle.participants) p.id: p};
  return guestIdsToday
      .map((id) => peopleById[id])
      .whereType<Participant>()
      .toList();
}

double ronTotalForPerson(List<LiftEvent> dayEvents, String personId) {
  return dayEvents
      .where((e) =>
          e.personId == personId && e.pricingMode == LiftPricingMode.directRon)
      .fold<double>(0, (sum, e) => sum + e.directCostRon);
}

List<LiftEvent> liftEventsForPersonSorted(
  List<LiftEvent> dayEvents,
  String personId,
) {
  final list = dayEvents.where((e) => e.personId == personId).toList()
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  return list;
}

Future<void> callParticipantPhone(String phone) async {
  final dialable = FormValidators.canonicalizePhone(phone);
  final uri = Uri(scheme: 'tel', path: dialable.isNotEmpty ? dialable : phone.trim());
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}

Future<void> pickAndUpdateGroupPhoto(
  BuildContext context,
  WidgetRef ref, {
  required String campId,
  required SkiGroup group,
}) async {
  final l10n = ref.read(l10nProvider);
  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    await ref.read(groupLiftRepositoryProvider).updateGroupPhoto(
          campId: campId,
          groupId: group.id,
          photoBytes: bytes,
        );
    if (context.mounted) {
      AppSnackBar.instance.showSuccess(l10n.groupPhotoUpdatedSnack);
    }
  } catch (e) {
    if (context.mounted) {
      AppSnackBar.instance.showError('$e');
    }
  }
}
