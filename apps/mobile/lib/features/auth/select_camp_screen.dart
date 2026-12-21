import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';

class SelectCampScreen extends ConsumerWidget {
  const SelectCampScreen({super.key});

  Future<void> _showJoinDialog(BuildContext context, WidgetRef ref) async {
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
          builder: (ctx, setState) {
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
                          setState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            final camp = await ref
                                .read(campRepositoryProvider)
                                .joinCampByCode(joinCode: ctrl.text, user: user);
                            if (camp == null) {
                              setState(() {
                                error = s.invalidCampCode;
                                busy = false;
                              });
                              return;
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            ref.read(activeCampIdProvider.notifier).state = camp.id;
                            ref.read(selectedSkiDayProvider.notifier).state =
                                camp.skiDays.isNotEmpty ? camp.skiDays.first : null;
                          } on FormatException catch (e) {
                            setState(() {
                              error = e.message == 'EXPIRED_CODE'
                                  ? (s.isRo
                                      ? 'Acest cod de tabără a expirat.'
                                      : 'This camp code has expired.')
                                  : s.invalidCampCode;
                              busy = false;
                            });
                          } catch (_) {
                            setState(() {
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

  String _campTypeLabel(Camp camp, bool isRo) {
    switch (camp.campType) {
      case CampType.adultSki:
        return isRo ? 'Schi Adulți' : 'Adult Ski';
      case CampType.adultSnowboard:
        return isRo ? 'Snowboard' : 'Snowboard';
      case CampType.adultMixed:
        return isRo ? 'Schi & Snowboard' : 'Ski & Snowboard';
      case CampType.adolescents:
        return isRo ? 'Adolescenți' : 'Adolescents';
      case CampType.kids:
        return isRo ? 'Tabără Copii (A + C)' : 'Kids Camp (A + C)';
      case CampType.skiTouring:
        return isRo ? 'Ski de Tură (Multi-locație)' : 'Ski Touring (Multi-resort)';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final campsAsync = ref.watch(enrolledCampsProvider);
    final theme = Theme.of(context);
    final isAdmin = user?.role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        title: Text(s.selectCamp),
        actions: [
          IconButton(
            tooltip: s.logout,
            icon: const Icon(Icons.logout),
            onPressed: () => signOutAll(ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showJoinDialog(context, ref),
        icon: const Icon(Icons.qr_code_2_rounded),
        label: Text(s.joinWithCode),
      ),
      body: Column(
        children: [
          Expanded(
            child: campsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('$err')),
              data: (camps) {
                if (camps.isEmpty) {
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
                          if (isAdmin) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.isRo
                                  ? 'Ca Admin, poți importa taberele din fișierele Excel (.xlsx) din tab-ul Setări → Admin Firebase.'
                                  : 'As Admin, you can import camps from Excel (.xlsx) files under Settings → Firebase Admin.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => _showJoinDialog(context, ref),
                            icon: const Icon(Icons.add),
                            label: Text(s.joinWithCode),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                  itemCount: camps.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, idx) {
                    final camp = camps[idx];
                    final cover = kCampCoverImages[camp.campType];
                    final typeColor = AppTheme.colorForCampType(camp.campType);
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('camp_card_${camp.id}'),
                        onTap: () {
                          ref.read(activeCampIdProvider.notifier).state = camp.id;
                          ref.read(selectedSkiDayProvider.notifier).state =
                              camp.skiDays.isNotEmpty ? camp.skiDays.first : null;
                        },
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
                                      errorBuilder: (_, __, ___) => Container(
                                        color: typeColor,
                                      ),
                                    )
                                  else
                                    Container(color: typeColor),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.12),
                                          Colors.black.withValues(alpha: 0.74),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 10,
                                    left: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: typeColor,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _campTypeLabel(camp, s.isRo),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (camp.isLocked)
                                    Positioned(
                                      top: 10,
                                      right: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.crimson,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          s.isRo ? 'BLOCATĂ' : 'LOCKED',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      camp.skiDays.isEmpty
                                          ? camp.campCode
                                          : '${camp.skiDays.first} → ${camp.skiDays.last} (${camp.skiDays.length} ${s.isRo ? 'zile' : 'days'})',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (isAdmin && camp.joinCode.isNotEmpty) ...[
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: camp.joinCode),
                                        );
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            behavior: SnackBarBehavior.floating,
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
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.sprucePrimary
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.key_rounded,
                                              size: 13,
                                              color: AppTheme.sprucePrimary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              camp.joinCode,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.sprucePrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
