import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'add_lift_sheet.dart';
import 'person_lifts_sheet.dart';
import 'whatsapp_summary_sheet.dart';

class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key});

  Participant _resolveInstructor(CampBundle bundle, AppUser user) {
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

  SkiGroup? _resolveGroup(CampBundle bundle, AppUser user, Participant instructor) {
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

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _pickAndUpdateGroupPhoto(
    BuildContext context,
    WidgetRef ref, {
    required String campId,
    required SkiGroup group,
  }) async {
    final s = ref.read(stringsProvider);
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
      await ref.read(campRepositoryProvider).updateGroupPhoto(
            campId: campId,
            groupId: group.id,
            photoBytes: bytes,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
            content: Text(
              s.isRo ? 'Poza grupei a fost actualizată ✓' : 'Group photo updated ✓',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
    }
  }

  /// WoltModalSheet allowing an instructor without a group yet to create their own group
  /// (name + optional group photo), preserving the v1 workflow.
  Future<void> _showCreateGroupModal(
    BuildContext context,
    WidgetRef ref, {
    required CampBundle bundle,
    required AppUser user,
  }) async {
    final s = ref.read(stringsProvider);
    String groupName = user.firstName;
    final photoBytesNotifier = ValueNotifier<Uint8List?>(null);
    final busyNotifier = ValueNotifier<bool>(false);

    await WoltModalSheet.show<void>(
      context: context,
      useRootNavigator: true,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) => [
        WoltModalSheetPage(
          isTopBarLayerAlwaysVisible: true,
          topBarTitle: Text(
            s.createMyGroup,
            style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          trailingNavBarWidget: IconButton(
            padding: const EdgeInsets.all(14),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
          stickyActionBar: ValueListenableBuilder<bool>(
            valueListenable: busyNotifier,
            builder: (_, busy, __) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                key: const Key('confirm_create_group_btn'),
                onPressed: busy
                    ? null
                    : () async {
                        final name = groupName.trim();
                        if (name.isEmpty) return;
                        busyNotifier.value = true;
                        try {
                          await ref.read(campRepositoryProvider).createSkiGroup(
                                campId: bundle.camp.id,
                                name: name,
                                instructorUid: user.uid,
                                instructorName: user.fullName,
                                photoBytes: photoBytesNotifier.value,
                              );
                          if (modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                        } finally {
                          busyNotifier.value = false;
                        }
                      },
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(s.createMyGroup),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('create_group_name_input'),
                  initialValue: groupName,
                  autofocus: true,
                  onChanged: (v) => groupName = v,
                  decoration: InputDecoration(labelText: s.groupNameLabel),
                ),
                const SizedBox(height: 14),
                ValueListenableBuilder<Uint8List?>(
                  valueListenable: photoBytesNotifier,
                  builder: (_, bytes, __) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (bytes != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            bytes,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picker = ImagePicker();
                          final picked = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1024,
                            imageQuality: 80,
                          );
                          if (picked != null) {
                            photoBytesNotifier.value = await picked.readAsBytes();
                          }
                        },
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: Text(s.groupPhotoLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 2-page WoltModalSheet:
  /// - Page 0: Search existing camp participants (with move confirmation) + "+ Add new student" button
  /// - Page 1: Create a missing student (marked `addedByInstructor: true` for reception)
  Future<void> _showAddStudentModal(
    BuildContext context,
    WidgetRef ref, {
    required CampBundle bundle,
    required SkiGroup group,
  }) async {
    final s = ref.read(stringsProvider);
    final isKidsCamp = bundle.camp.campType == CampType.kids;
    final phoneFieldLabel = isKidsCamp
        ? (s.isRo ? 'Telefon participant / părinte' : 'Student / parent phone')
        : s.phoneLabel;
    final skipPhoneLabel = s.isRo
        ? 'Nu are telefon / completez mai târziu'
        : 'No phone / I will add it later';

    final pageIndexNotifier = ValueNotifier<int>(0);
    final searchNotifier = ValueNotifier<String>('');
    final firstNameNotifier = ValueNotifier<String>('');
    String lastName = '';
    final phoneNotifier = ValueNotifier<String>('');
    final skipPhoneNotifier = ValueNotifier<bool>(false);
    String comment = '';
    final savingNewNotifier = ValueNotifier<bool>(false);

    await WoltModalSheet.show<void>(
      context: context,
      useRootNavigator: true,
      pageIndexNotifier: pageIndexNotifier,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) => [
        // PAGE 0: Search existing students
        WoltModalSheetPage(
          isTopBarLayerAlwaysVisible: true,
          forceMaxHeight: true,
          topBarTitle: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.addStudentToGroup,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Text(
                '${s.isRo ? 'Grupa' : 'Group'} ${group.name}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.sprucePrimary,
                ),
              ),
            ],
          ),
          trailingNavBarWidget: IconButton(
            padding: const EdgeInsets.all(14),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
          child: ValueListenableBuilder<String>(
            valueListenable: searchNotifier,
            builder: (ctx, search, _) {
              final candidates = bundle.participants.where((p) {
                if (p.isInstructor || p.currentGroupId == group.id) return false;
                if (search.trim().isEmpty) return true;
                return '${p.fullName} ${p.currentGroupName ?? ''}'
                    .toLowerCase()
                    .contains(search.trim().toLowerCase());
              }).toList();

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const Key('add_student_search_input'),
                      autofocus: true,
                      onChanged: (v) => searchNotifier.value = v,
                      decoration: InputDecoration(
                        hintText: s.searchParticipant,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('open_add_missing_student_btn'),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: Text(s.addMissingStudent),
                      onPressed: () {
                        final q = search.trim();
                        if (q.isNotEmpty) {
                          final parts = q.split(RegExp(r'\s+'));
                          firstNameNotifier.value = parts.first;
                          lastName =
                              parts.length > 1 ? parts.sublist(1).join(' ') : '';
                        }
                        pageIndexNotifier.value = 1;
                      },
                    ),
                    const SizedBox(height: 10),
                    if (candidates.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          s.isRo
                              ? 'Niciun rezultat în lista existentă. Folosește butonul de mai sus pentru a adăuga un elev nou.'
                              : 'No match in the existing list. Tap the button above to add a new student.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ...List.generate(candidates.length, (idx) {
                        final p = candidates[idx];
                        final hasPhone = (p.phone ?? '').trim().isNotEmpty;
                        final groupSub = p.currentGroupName != null
                            ? '${s.isRo ? 'Grupa actuală' : 'Current group'}: ${p.currentGroupName}'
                            : (s.isRo ? 'Nealocat' : 'Unassigned');
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (idx > 0) const Divider(height: 1),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                p.fullName,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                hasPhone
                                    ? groupSub
                                    : '$groupSub · ${s.isRo ? 'Fără telefon' : 'No phone'}',
                              ),
                              trailing: FilledButton(
                                key: Key('assign_student_btn_${p.id}'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () async {
                                  final isMoving = p.currentGroupName != null &&
                                      p.currentGroupName!.isNotEmpty;
                                  String? enteredPhone;

                                  if (!hasPhone) {
                                    // Prompt for phone number OR mandatory skip checkbox
                                    final phoneResult =
                                        await showDialog<({bool confirmed, String? phone})>(
                                      context: ctx,
                                      builder: (dCtx) {
                                        final phoneCtrl = TextEditingController();
                                        bool skipPhone = false;
                                        return StatefulBuilder(
                                          builder: (dCtx, setDialogState) {
                                            final canConfirm =
                                                phoneCtrl.text.trim().isNotEmpty ||
                                                    skipPhone;
                                            return AlertDialog(
                                              title: Text(
                                                '${s.isRo ? 'Telefon' : 'Phone'} · ${p.fullName}',
                                              ),
                                              content: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  if (isMoving) ...[
                                                    Container(
                                                      padding: const EdgeInsets.all(8),
                                                      margin: const EdgeInsets.only(
                                                          bottom: 10),
                                                      decoration: BoxDecoration(
                                                        color: AppTheme.amber
                                                            .withValues(alpha: 0.12),
                                                        borderRadius:
                                                            BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        s.moveFromGroupBody(
                                                          p.fullName,
                                                          p.currentGroupName!,
                                                        ),
                                                        style: const TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight.w600,
                                                          color: AppTheme.amber,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  Text(
                                                    s.isRo
                                                        ? 'Numărul de telefon lipsește. Introdu-l acum pentru urgențe pe pârtie sau bifează mai jos.'
                                                        : 'Phone number is missing. Add it for slope emergencies or tick the skip option below.',
                                                    style: Theme.of(dCtx)
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                                  const SizedBox(height: 12),
                                                  TextField(
                                                    key: const Key(
                                                      'assign_student_phone_input',
                                                    ),
                                                    controller: phoneCtrl,
                                                    autofocus: true,
                                                    keyboardType: TextInputType.phone,
                                                    onChanged: (val) {
                                                      setDialogState(() {
                                                        if (val.trim().isNotEmpty &&
                                                            skipPhone) {
                                                          skipPhone = false;
                                                        }
                                                      });
                                                    },
                                                    decoration: InputDecoration(
                                                      labelText: phoneFieldLabel,
                                                      prefixIcon: const Icon(
                                                        Icons.phone_outlined,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  CheckboxListTile(
                                                    key: const Key(
                                                      'assign_student_skip_phone_cb',
                                                    ),
                                                    contentPadding: EdgeInsets.zero,
                                                    dense: true,
                                                    controlAffinity:
                                                        ListTileControlAffinity.leading,
                                                    value: skipPhone,
                                                    onChanged: (v) {
                                                      setDialogState(() {
                                                        skipPhone = v ?? false;
                                                      });
                                                    },
                                                    title: Text(
                                                      skipPhoneLabel,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(dCtx).pop(
                                                    (confirmed: false, phone: null),
                                                  ),
                                                  child: Text(s.cancel),
                                                ),
                                                FilledButton(
                                                  key: const Key(
                                                    'confirm_assign_student_phone_btn',
                                                  ),
                                                  onPressed: canConfirm
                                                      ? () => Navigator.of(dCtx).pop((
                                                            confirmed: true,
                                                            phone: skipPhone
                                                                ? null
                                                                : phoneCtrl.text.trim(),
                                                          ))
                                                      : null,
                                                  child: Text(
                                                    isMoving
                                                        ? s.move
                                                        : (s.isRo
                                                            ? 'Adaugă în grupă'
                                                            : 'Add to group'),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        );
                                      },
                                    );
                                    if (phoneResult == null ||
                                        !phoneResult.confirmed) {
                                      return;
                                    }
                                    enteredPhone = phoneResult.phone;
                                  } else if (isMoving) {
                                    final ok = await showDialog<bool>(
                                      context: ctx,
                                      builder: (dCtx) => AlertDialog(
                                        title: Text(s.moveFromGroupTitle),
                                        content: Text(
                                          s.moveFromGroupBody(
                                            p.fullName,
                                            p.currentGroupName!,
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(dCtx).pop(false),
                                            child: Text(s.cancel),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.of(dCtx).pop(true),
                                            child: Text(s.move),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok != true) return;
                                  }

                                  final currentUser =
                                      ref.read(currentUserProvider).valueOrNull;
                                  await ref
                                      .read(campRepositoryProvider)
                                      .assignParticipantToGroup(
                                        campId: bundle.camp.id,
                                        participantId: p.id,
                                        groupId: group.id,
                                        groupName: group.name,
                                        actorUid:
                                            currentUser?.uid ?? group.instructorUid,
                                        actorName: currentUser?.fullName ??
                                            group.instructorName,
                                        phone: enteredPhone,
                                      );
                                  if (modalContext.mounted) {
                                    Navigator.of(modalContext).pop();
                                  }
                                },
                                child: Text(s.isRo ? 'Adaugă' : 'Add'),
                              ),
                            ),
                          ],
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ),
        // PAGE 1: Create missing student (addedByInstructor = true)
        WoltModalSheetPage(
          isTopBarLayerAlwaysVisible: true,
          leadingNavBarWidget: IconButton(
            padding: const EdgeInsets.all(14),
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => pageIndexNotifier.value = 0,
          ),
          topBarTitle: Text(
            s.isRo ? 'Elev nou în tabără' : 'New Camp Student',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          trailingNavBarWidget: IconButton(
            padding: const EdgeInsets.all(14),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
          stickyActionBar: ListenableBuilder(
            listenable: Listenable.merge([
              savingNewNotifier,
              firstNameNotifier,
              phoneNotifier,
              skipPhoneNotifier,
            ]),
            builder: (_, __) {
              final busy = savingNewNotifier.value;
              final fn = firstNameNotifier.value.trim();
              final ph = phoneNotifier.value.trim();
              final skip = skipPhoneNotifier.value;
              final canSave = !busy && fn.isNotEmpty && (ph.isNotEmpty || skip);
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton.icon(
                  key: const Key('save_missing_student_btn'),
                  onPressed: !canSave
                      ? null
                      : () async {
                          savingNewNotifier.value = true;
                          try {
                            final currentUser =
                                ref.read(currentUserProvider).valueOrNull;
                            await ref
                                .read(campRepositoryProvider)
                                .addParticipantByInstructor(
                                  campId: bundle.camp.id,
                                  firstName: fn,
                                  lastName: lastName.trim(),
                                  phone: skip ? '' : ph,
                                  comment: comment,
                                  groupId: group.id,
                                  groupName: group.name,
                                  actorUid:
                                      currentUser?.uid ?? group.instructorUid,
                                  actorName: currentUser?.fullName ??
                                      group.instructorName,
                                );
                            if (modalContext.mounted) {
                              Navigator.of(modalContext).pop();
                            }
                          } finally {
                            savingNewNotifier.value = false;
                          }
                        },
                  icon: const Icon(Icons.check_rounded),
                  label: Text(s.save),
                ),
              );
            },
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s.isRo
                        ? 'Elevul va fi marcat cu „${s.addedByInstructorBadge}” ca recepția să îl vadă imediat în decont.'
                        : 'This student will be flagged "${s.addedByInstructorBadge}" so reception spots them in settlement.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.amber,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('new_student_first_name'),
                        initialValue: firstNameNotifier.value,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (v) => firstNameNotifier.value = v,
                        decoration: InputDecoration(labelText: s.firstName),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const Key('new_student_last_name'),
                        initialValue: lastName,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (v) => lastName = v,
                        decoration: InputDecoration(labelText: s.lastName),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('new_student_phone'),
                  initialValue: phoneNotifier.value,
                  onChanged: (v) {
                    phoneNotifier.value = v;
                    if (v.trim().isNotEmpty && skipPhoneNotifier.value) {
                      skipPhoneNotifier.value = false;
                    }
                  },
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: phoneFieldLabel,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<bool>(
                  valueListenable: skipPhoneNotifier,
                  builder: (_, skip, __) => CheckboxListTile(
                    key: const Key('new_student_skip_phone_cb'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: skip,
                    onChanged: (v) => skipPhoneNotifier.value = v ?? false,
                    title: Text(
                      skipPhoneLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: comment,
                  onChanged: (v) => comment = v,
                  decoration: InputDecoration(
                    labelText: s.commentLabel,
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _shortDayLabel(String isoDate) {
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    const months = [
      'Ian', 'Feb', 'Mar', 'Apr', 'Mai', 'Iun',
      'Iul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isDemo = ref.watch(isDemoModeProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundleAsync = ref.watch(activeCampBundleProvider);
    final selectedDay = ref.watch(effectiveSkiDayProvider);
    final theme = Theme.of(context);

    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final border = AppTheme.subtleBorder(context);

    return bundleAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (err, _) => Scaffold(
        body: SafeArea(child: Center(child: Text('$err'))),
      ),
      data: (bundle) {
        if (bundle == null || user == null) {
          return Scaffold(
            body: SafeArea(child: Center(child: Text(s.noCampsYet))),
          );
        }

        final camp = bundle.camp;
        final instructor = _resolveInstructor(bundle, user);
        final group = _resolveGroup(bundle, user, instructor);

        final groupStudents = bundle.participants
            .where((p) =>
                !p.isInstructor && group != null && p.currentGroupId == group.id)
            .toList();

        final allCardBalances = CampLogic.computeCardBalances(
          cards: bundle.cards,
          liftEvents: bundle.liftEvents,
        );
        final myCardBalances = allCardBalances
            .where((c) =>
                c.card.assignedInstructorUid == user.uid ||
                c.card.assignedInstructorUid == instructor.id)
            .toList();

        final dayPts = CampLogic.pointsByPersonForDay(
          liftEvents: bundle.liftEvents,
          day: selectedDay,
        );

        final dayEvents = bundle.liftEvents
            .where((e) => !e.deleted && e.day == selectedDay)
            .toList();

        final groupStudentIds = groupStudents.map((e) => e.id).toSet();
        final guestIdsToday = <String>{};
        for (final ev in dayEvents) {
          if ((ev.isGuestLift ||
                  (!ev.personIsInstructor &&
                      !groupStudentIds.contains(ev.personId))) &&
              (ev.recordedByUid == user.uid ||
                  ev.recordedByUid == instructor.id)) {
            guestIdsToday.add(ev.personId);
          }
        }
        final peopleById = {for (final p in bundle.participants) p.id: p};
        final guestsToday = guestIdsToday
            .map((id) => peopleById[id])
            .whereType<Participant>()
            .toList();

        final selectedDayIndex = camp.skiDays.indexOf(selectedDay);
        final totalDayLabel = selectedDayIndex >= 0
            ? 'Total Z${selectedDayIndex + 1}'
            : (s.isRo ? 'Total azi' : 'Today');
        final groupDayTotal = (dayPts[instructor.id] ?? 0) +
            groupStudents.fold<int>(
              0,
              (sum, st) => sum + (dayPts[st.id] ?? 0),
            ) +
            guestsToday.fold<int>(
              0,
              (sum, g) => sum + (dayPts[g.id] ?? 0),
            );

        final statusColor = isDemo
            ? primary
            : (isOnline ? AppTheme.emerald : AppTheme.amber);
        final statusLabel = isDemo
            ? 'Demo'
            : (isOnline ? 'Online' : 'Offline');

        return Scaffold(
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(
              bottom: AppTheme.floatingDockClearance - 8,
            ),
            child: FloatingActionButton.extended(
              key: const Key('open_add_lift_btn'),
              heroTag: 'group_add_lift_fab',
              tooltip: s.addLift,
              backgroundColor: camp.isLocked
                  ? theme.colorScheme.surfaceContainerHighest
                  : primary,
              foregroundColor: camp.isLocked
                  ? theme.colorScheme.onSurfaceVariant
                  : onPrimary,
              elevation: camp.isLocked ? 0 : 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFab),
              ),
              onPressed: camp.isLocked
                  ? null
                  : () async {
                      final added = await AddLiftModal.show(
                        context: context,
                        ref: ref,
                        bundle: bundle,
                        day: selectedDay,
                        instructor: instructor,
                        groupStudents: groupStudents,
                        instructorCardBalances: myCardBalances,
                      );
                      if (added != null && added > 0 && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            margin: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              AppTheme.floatingDockClearance + 12,
                            ),
                            duration: const Duration(seconds: 2),
                            content: Text(
                              s.isRo
                                  ? 'Urcare salvată pentru $added persoane ✓'
                                  : 'Lift saved for $added people ✓',
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.add_rounded, size: 22),
              label: Text(s.isRo ? 'Urcare' : 'Add Lift'),
            ),
          ),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                14,
                10,
                14,
                AppTheme.floatingDockClearance + 76,
              ),
              children: [
                // 1. Compact Scrollable Inline Header (No fixed AppBar!)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${camp.name} · $statusLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            group != null
                                ? '${s.isRo ? 'Grupa' : 'Group'} ${group.name}'
                                : instructor.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const Key('whatsapp_report_btn'),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSmall),
                          onTap: () {
                            WhatsAppSummarySheet.show(
                              context: context,
                              ref: ref,
                              bundle: bundle,
                              day: selectedDay,
                              instructor: instructor,
                              groupStudents: groupStudents,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            decoration: AppTheme.cardDecoration(
                              context,
                              radius: AppTheme.radiusSmall,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.chat_outlined,
                                  size: 16,
                                  color: primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  s.isRo ? 'Raport' : 'Report',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (camp.isLocked) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.crimson,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusControl),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.campLocked,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // 2. Compact Top Summary Strip: Days Z1..Z5 + Physical Cards + Daily Total
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (camp.skiDays.isNotEmpty) ...[
                        SizedBox(
                          height: 34,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: camp.skiDays.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (_, idx) {
                              final day = camp.skiDays[idx];
                              final isSelected = day == selectedDay;
                              return InkWell(
                                borderRadius: BorderRadius.circular(9),
                                onTap: () {
                                  ref
                                      .read(selectedSkiDayProvider.notifier)
                                      .state = day;
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected ? primary : surfaceAlt,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Z${idx + 1} · ${_shortDayLabel(day)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected ? onPrimary : muted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: border),
                        ),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: myCardBalances.isNotEmpty
                                ? Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: myCardBalances.map((info) {
                                      final typeLabel = info.card.cardType ==
                                              PricingCategory.child
                                          ? 'C'
                                          : 'A';
                                      final accent =
                                          info.isLow ? AppTheme.amber : primary;
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(
                                            alpha: info.isLow ? 0.14 : 0.10,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: accent,
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                typeLabel,
                                                style: TextStyle(
                                                  color: info.isLow
                                                      ? Colors.white
                                                      : onPrimary,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              '${info.card.serialNumber}: ',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: muted,
                                              ),
                                            ),
                                            Text(
                                              '${info.estimatedRemaining} ${s.ptsUnit}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: accent,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            if (info.isLow) ...[
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.warning_amber_rounded,
                                                size: 14,
                                                color: accent,
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  )
                                : Row(
                                    children: [
                                      Icon(
                                        Icons.groups_outlined,
                                        size: 16,
                                        color: muted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${groupStudents.length} ${s.isRo ? 'elevi în grupă' : 'students in group'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                totalDayLabel.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: muted,
                                ),
                              ),
                              Text(
                                '$groupDayTotal ${s.ptsUnit}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 3. Persistent in-app transfer notices
                ...bundle.transferNotices
                    .where((n) =>
                        !n.acknowledged &&
                        (n.fromInstructorUid == user.uid ||
                            n.fromInstructorUid == instructor.id))
                    .map((notice) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            key: Key('transfer_notice_${notice.id}'),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.10),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusCard),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.swap_horiz_rounded,
                                    color: onPrimary,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    s.transferNoticeText(
                                      notice.participantName,
                                      notice.toGroupName ?? '-',
                                      notice.movedByName,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                TextButton(
                                  key: Key('ack_transfer_${notice.id}'),
                                  onPressed: () {
                                    ref
                                        .read(campRepositoryProvider)
                                        .acknowledgeTransferNotice(
                                          campId: camp.id,
                                          noticeId: notice.id,
                                        );
                                  },
                                  child: Text(s.acknowledgeNotice),
                                ),
                              ],
                            ),
                          ),
                        )),

                // 4. Create group CTA if instructor doesn't have a group yet
                if (group == null && !camp.isLocked) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.cardDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.isRo
                              ? 'Nu ai încă o grupă creată în această tabără.'
                              : 'You don\'t have a ski group in this camp yet.',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          key: const Key('create_my_group_btn'),
                          onPressed: () => _showCreateGroupModal(
                            context,
                            ref,
                            bundle: bundle,
                            user: user,
                          ),
                          icon: const Icon(Icons.group_add_rounded),
                          label: Text(s.createMyGroup),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // 5. Optional Group Selfie Banner (if uploaded)
                if (group != null &&
                    group.photoUrl != null &&
                    group.photoUrl!.isNotEmpty) ...[
                  Container(
                    decoration: AppTheme.cardDecoration(context),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: camp.isLocked
                          ? null
                          : () => _pickAndUpdateGroupPhoto(
                                context,
                                ref,
                                campId: camp.id,
                                group: group,
                              ),
                      child: SizedBox(
                        height: 118,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AppPhotoView(
                              photoUrl: group.photoUrl,
                              width: double.infinity,
                              height: 118,
                              fallback: Container(color: AppTheme.sprucePrimary),
                            ),
                            Positioned(
                              right: 10,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.60),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      s.changeGroupPhoto,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // 6. Instructor compact card
                Container(
                  decoration: AppTheme.cardDecoration(context),
                  clipBehavior: Clip.antiAlias,
                  child: _PersonTileRow(
                    person: instructor,
                    photoUrl: user.photoUrl,
                    subtitle: s.instructorRole,
                    categoryBadge: 'IN',
                    pointsToday: dayPts[instructor.id] ?? 0,
                    ronToday: _ronTotal(dayEvents, instructor.id),
                    ptsUnit: s.ptsUnit,
                    isInstructor: true,
                    onTap: () => PersonLiftsSheet.show(
                      context: context,
                      bundle: bundle,
                      person: instructor,
                      day: selectedDay,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 7. Group Students header + Group Photo & Add Student actions
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.isRo ? 'Elevii grupei' : 'Group Students'} (${groupStudents.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    if (group != null &&
                        !camp.isLocked &&
                        (group.photoUrl == null || group.photoUrl!.isEmpty))
                      IconButton(
                        tooltip: s.groupPhotoLabel,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.add_a_photo_outlined,
                          size: 19,
                          color: primary,
                        ),
                        onPressed: () => _pickAndUpdateGroupPhoto(
                          context,
                          ref,
                          campId: camp.id,
                          group: group,
                        ),
                      ),
                    if (group != null && !camp.isLocked)
                      TextButton.icon(
                        key: const Key('open_add_student_btn'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: primary,
                        ),
                        onPressed: () => _showAddStudentModal(
                          context,
                          ref,
                          bundle: bundle,
                          group: group,
                        ),
                        icon: const Icon(Icons.person_add_outlined, size: 17),
                        label: Text(
                          s.isRo ? '+ Elev' : '+ Student',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // 8. Grouped Students Roster Card (Crisp, compact & scannable)
                if (groupStudents.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.cardDecoration(context),
                    child: Text(
                      s.isRo
                          ? 'Nu ai încă elevi în grupă. Apasă „+ Elev” pentru a adăuga.'
                          : 'No students in your group yet. Tap "+ Student" to add.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: muted,
                      ),
                    ),
                  )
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
                          if (st.addedByInstructor) s.addedByInstructorBadge,
                          if (st.comment != null &&
                              st.comment!.trim().isNotEmpty)
                            st.comment!.trim(),
                        ];
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (idx > 0) Divider(height: 1, color: border),
                            _PersonTileRow(
                              person: st,
                              subtitle: subParts.isNotEmpty
                                  ? subParts.join(' · ')
                                  : null,
                              categoryBadge:
                                  cat == PricingCategory.child ? 'C' : 'A',
                              pointsToday: dayPts[st.id] ?? 0,
                              ronToday: _ronTotal(dayEvents, st.id),
                              ptsUnit: s.ptsUnit,
                              onCall: st.phone != null &&
                                      st.phone!.trim().isNotEmpty
                                  ? () => _callPhone(st.phone!)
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

                // 9. Guest lifts recorded today
                if (guestsToday.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    s.isRo
                        ? 'Alți participanți / mutați azi (${guestsToday.length})'
                        : 'Guests / transferred lifts today (${guestsToday.length})',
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
                        final cat = g.effectiveCategory(camp.pricingCategory);
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (idx > 0) Divider(height: 1, color: border),
                            _PersonTileRow(
                              person: g,
                              subtitle:
                                  '${s.guestBadge}${g.currentGroupName != null ? ' · ${g.currentGroupName}' : ''}',
                              categoryBadge:
                                  cat == PricingCategory.child ? 'C' : 'A',
                              pointsToday: dayPts[g.id] ?? 0,
                              ronToday: _ronTotal(dayEvents, g.id),
                              ptsUnit: s.ptsUnit,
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
              ],
            ),
          ),
        );
      },
    );
  }

  double _ronTotal(List<LiftEvent> dayEvents, String personId) {
    return dayEvents
        .where((e) =>
            e.personId == personId && e.pricingMode == LiftPricingMode.directRon)
        .fold<double>(0, (sum, e) => sum + e.directCostRon);
  }
}

class _PersonTileRow extends StatelessWidget {
  final Participant person;
  final String? photoUrl;
  final String? subtitle;
  final String categoryBadge;
  final int pointsToday;
  final double ronToday;
  final String ptsUnit;
  final bool isInstructor;
  final VoidCallback? onCall;
  final VoidCallback onTap;

  const _PersonTileRow({
    required this.person,
    this.photoUrl,
    this.subtitle,
    required this.categoryBadge,
    required this.pointsToday,
    required this.ronToday,
    required this.ptsUnit,
    this.isInstructor = false,
    this.onCall,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final muted = AppTheme.mutedText(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AppPhotoView(
                  photoUrl: photoUrl,
                  width: 36,
                  height: 36,
                  fallback: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isInstructor
                          ? primary
                          : primary.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isInstructor ? 'IN' : categoryBadge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isInstructor ? onPrimary : primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (onCall != null) ...[
                const SizedBox(width: 6),
                Material(
                  color: surfaceAlt,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: onCall,
                    child: Tooltip(
                      message: 'Call',
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.phone_outlined,
                          size: 17,
                          color: primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pointsToday > 0
                          ? primary.withValues(alpha: 0.11)
                          : surfaceAlt,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '$pointsToday $ptsUnit',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: pointsToday > 0 ? primary : muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (ronToday > 0) ...[
                    const SizedBox(height: 3),
                    Text(
                      '+${ronToday.toStringAsFixed(0)} RON',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.emerald,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
