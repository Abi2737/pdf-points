import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';

class SelectCampScreen extends ConsumerStatefulWidget {
  const SelectCampScreen({super.key});

  @override
  ConsumerState<SelectCampScreen> createState() => _SelectCampScreenState();
}

class _SelectCampScreenState extends ConsumerState<SelectCampScreen> {
  bool _showPastCamps = false;
  bool _fabExpanded = false;

  Future<void> _showJoinDialog(BuildContext context) async {
    final s = ref.read(stringsProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final ctrl = TextEditingController();
    String? error;
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(s.joinWithCode),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: InputDecoration(hintText: s.campCodeHint),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: const TextStyle(color: AppTheme.crimson, fontSize: 13),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setDialogState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            final camp = await ref
                                .read(campRepositoryProvider)
                                .joinCampByCode(joinCode: ctrl.text, user: user);
                            if (camp == null) {
                              setDialogState(() {
                                error = s.invalidCampCode;
                                busy = false;
                              });
                              return;
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            await selectActiveCamp(ref, camp);
                            if (context.mounted) {
                              context.go('/group');
                            }
                          } on FormatException catch (e) {
                            setDialogState(() {
                              error = e.message == 'EXPIRED_CODE'
                                  ? (s.isRo
                                      ? 'Acest cod de tabără a expirat.'
                                      : 'This camp code has expired.')
                                  : s.invalidCampCode;
                              busy = false;
                            });
                          } catch (_) {
                            setDialogState(() {
                              error = s.invalidCampCode;
                              busy = false;
                            });
                          }
                        },
                  child: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(s.join),
                ),
              ],
            );
          },
        );
      },
    );
    ctrl.dispose();
  }

  (String label, Color color) _statusBadge(
    Camp camp,
    CampTimeState timeState,
    bool isRo,
  ) {
    if (camp.status == CampStatus.locked) {
      return (isRo ? 'BLOCATĂ' : 'LOCKED', AppTheme.crimson);
    }
    if (camp.status == CampStatus.archived) {
      return (isRo ? 'ARHIVATĂ' : 'ARCHIVED', const Color(0xFF607D8B));
    }
    switch (timeState) {
      case CampTimeState.live:
        return ('LIVE', AppTheme.emerald);
      case CampTimeState.upcoming:
        return (isRo ? 'VIITOARE' : 'UPCOMING', AppTheme.sprucePrimary);
      case CampTimeState.past:
        return (isRo ? 'TRECUTĂ' : 'PAST', const Color(0xFF607D8B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final activeCampId = ref.watch(activeCampIdProvider);
    final campsAsync = ref.watch(enrolledCampsProvider);
    final theme = Theme.of(context);
    final isAdmin = user?.isAdmin ?? false;
    final canCreate = user?.canCreateCamps ?? false;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        title: Text(
          isAdmin
              ? (s.isRo ? 'Toate taberele' : 'All Camps')
              : (s.isRo ? 'Taberele mele' : 'My Camps'),
        ),
      ),
      floatingActionButton: canCreate && user != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_fabExpanded) ...[
                  FloatingActionButton.extended(
                    key: const Key('fab_import_excel'),
                    heroTag: 'fab_import_excel',
                    backgroundColor: AppTheme.sprucePrimary,
                    foregroundColor: Colors.white,
                    onPressed: () {
                      setState(() => _fabExpanded = false);
                      showImportExcelCampsDialog(context, ref, creator: user);
                    },
                    icon: const Icon(Icons.table_view_rounded),
                    label: Text(s.isRo ? 'Din Excel (.xlsx)' : 'From Excel (.xlsx)'),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    key: const Key('fab_create_manual'),
                    heroTag: 'fab_create_manual',
                    backgroundColor: AppTheme.sprucePrimary,
                    foregroundColor: Colors.white,
                    onPressed: () {
                      setState(() => _fabExpanded = false);
                      showCreateCampManuallySheet(context, ref, creator: user);
                    },
                    icon: const Icon(Icons.edit_calendar_rounded),
                    label: Text(s.isRo ? 'Creează manual' : 'Create manually'),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    key: const Key('fab_join_with_code'),
                    heroTag: 'fab_join_with_code',
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    foregroundColor: theme.colorScheme.onSurface,
                    onPressed: () {
                      setState(() => _fabExpanded = false);
                      _showJoinDialog(context);
                    },
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: Text(s.joinWithCode),
                  ),
                  const SizedBox(height: 12),
                ],
                FloatingActionButton(
                  key: const Key('add_camp_expand_fab'),
                  heroTag: 'add_camp_expand_fab',
                  backgroundColor: AppTheme.sprucePrimary,
                  foregroundColor: Colors.white,
                  onPressed: () => setState(() => _fabExpanded = !_fabExpanded),
                  child: AnimatedRotation(
                    turns: _fabExpanded ? 0.125 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.add_rounded, size: 28),
                  ),
                ),
              ],
            )
          : FloatingActionButton.extended(
              key: const Key('fab_join_with_code'),
              onPressed: () => _showJoinDialog(context),
              icon: const Icon(Icons.qr_code_2_rounded),
              label: Text(s.joinWithCode),
            ),
      body: Stack(
        children: [
          campsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('$err')),
            data: (allCamps) {
              final pastCount = allCamps
                  .where((c) => CampLogic.classifyCampTime(c) == CampTimeState.past)
                  .length;
              final visibleCamps = _showPastCamps
                  ? allCamps
                  : allCamps
                      .where((c) => CampLogic.classifyCampTime(c) != CampTimeState.past)
                      .toList();

              if (allCamps.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.terrain_outlined,
                          size: 64,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.noCampsYet,
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        if (canCreate) ...[
                          const SizedBox(height: 8),
                          Text(
                            s.isRo
                                ? 'Apasă butonul + din dreapta jos pentru a importa taberele din Excel (.xlsx) sau a crea una manual.'
                                : 'Tap the + button below to import camps from Excel (.xlsx) or create one manually.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _showJoinDialog(context),
                          icon: const Icon(Icons.qr_code_2_rounded),
                          label: Text(s.joinWithCode),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  if (pastCount > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                      child: Row(
                        children: [
                          Text(
                            s.isRo
                                ? '${visibleCamps.length} tabere afișate'
                                : '${visibleCamps.length} camps shown',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          FilterChip(
                            key: const Key('toggle_past_camps_btn'),
                            selected: _showPastCamps,
                            onSelected: (v) => setState(() => _showPastCamps = v),
                            label: Text(
                              s.isRo
                                  ? 'Arată trecute ($pastCount)'
                                  : 'Show past ($pastCount)',
                              style: const TextStyle(fontSize: 12),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: visibleCamps.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.history_rounded,
                                    size: 52,
                                    color: theme.colorScheme.outline,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.isRo
                                        ? 'Nu ai tabere active sau viitoare momentan.'
                                        : 'No active or upcoming camps right now.',
                                    style: theme.textTheme.titleSmall,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        setState(() => _showPastCamps = true),
                                    icon: const Icon(Icons.visibility_outlined),
                                    label: Text(
                                      s.isRo
                                          ? 'Arată taberele trecute ($pastCount)'
                                          : 'Show past camps ($pastCount)',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                            itemCount: visibleCamps.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 14),
                            itemBuilder: (context, idx) {
                              final camp = visibleCamps[idx];
                              final timeState = CampLogic.classifyCampTime(camp);
                              final (badgeLabel, badgeColor) =
                                  _statusBadge(camp, timeState, s.isRo);
                              final isSelectedActive = activeCampId == camp.id;
                              final canManageCamp = camp.isManagedBy(user);
                              final cover = kCampCoverImages[camp.campType];
                              final typeColor =
                                  AppTheme.colorForCampType(camp.campType);

                              return Card(
                                clipBehavior: Clip.antiAlias,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: isSelectedActive
                                      ? const BorderSide(
                                          color: AppTheme.sprucePrimary,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                ),
                                child: InkWell(
                                  key: Key('camp_card_${camp.id}'),
                                  onTap: () => context.push('/camps/${camp.id}'),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(
                                        height: 124,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (cover != null)
                                              Image.asset(
                                                cover,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    Container(color: typeColor),
                                              )
                                            else
                                              Container(color: typeColor),
                                            Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.black
                                                        .withValues(alpha: 0.14),
                                                    Colors.black
                                                        .withValues(alpha: 0.76),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              top: 10,
                                              left: 12,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: typeColor,
                                                      borderRadius:
                                                          BorderRadius.circular(20),
                                                    ),
                                                    child: Text(
                                                      campTypeDisplayLabel(
                                                        camp.campType,
                                                        s.isRo,
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight: FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                  if (!isAdmin && canManageCamp) ...[
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.black
                                                            .withValues(alpha: 0.55),
                                                        borderRadius:
                                                            BorderRadius.circular(20),
                                                      ),
                                                      child: Text(
                                                        s.isRo
                                                            ? 'RESPONSABIL'
                                                            : 'MANAGER',
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w800,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            Positioned(
                                              top: 10,
                                              right: 12,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: badgeColor,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  badgeLabel,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 14,
                                              right: 14,
                                              bottom: 12,
                                              child: Text(
                                                camp.name,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding:
                                            const EdgeInsets.fromLTRB(14, 10, 12, 10),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.calendar_today_outlined,
                                              size: 15,
                                              color:
                                                  theme.colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                camp.skiDays.isEmpty
                                                    ? camp.campCode
                                                    : '${camp.skiDays.first} → ${camp.skiDays.last}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (canManageCamp &&
                                                camp.joinCode.isNotEmpty) ...[
                                              InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                onTap: () {
                                                  Clipboard.setData(
                                                    ClipboardData(
                                                      text: camp.joinCode,
                                                    ),
                                                  );
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      behavior:
                                                          SnackBarBehavior.floating,
                                                      content: Text(
                                                        s.isRo
                                                            ? 'Cod copiat: ${camp.joinCode}'
                                                            : 'Code copied: ${camp.joinCode}',
                                                      ),
                                                    ),
                                                  );
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.sprucePrimary
                                                        .withValues(alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.key_rounded,
                                                        size: 12,
                                                        color: AppTheme.sprucePrimary,
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        camp.joinCode,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w800,
                                                          color:
                                                              AppTheme.sprucePrimary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                            ],
                                            FilledButton.tonal(
                                              key: Key('open_group_quick_${camp.id}'),
                                              style: FilledButton.styleFrom(
                                                minimumSize: const Size(0, 34),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                              ),
                                              onPressed: () async {
                                                await selectActiveCamp(ref, camp);
                                                if (context.mounted) {
                                                  context.go('/group');
                                                }
                                              },
                                              child: Text(
                                                isSelectedActive
                                                    ? (s.isRo
                                                        ? 'Activă ✓'
                                                        : 'Active ✓')
                                                    : (s.isRo
                                                        ? 'Grupa Mea'
                                                        : 'My Group'),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
          // Scrim behind the expanded FAB so tapping anywhere dismisses it cleanly
          if (_fabExpanded)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _fabExpanded = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
