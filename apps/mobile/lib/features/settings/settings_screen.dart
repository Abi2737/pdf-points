import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/auth/biometric_controller.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/offline_map_controller.dart';
import '../../core/providers/tracking_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';
import '../camps/pending_requests_widgets.dart';
import 'sheets/edit_profile_sheet.dart';
import 'sheets/offline_map_sheet.dart';
import 'widgets/settings_account_actions_card.dart';
import 'widgets/settings_admin_card.dart';
import 'widgets/settings_preferences_card.dart';
import 'widgets/settings_profile_card.dart';
import 'widgets/settings_slope_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _biometricBusy = false;

  Future<void> _openEditProfileSheet(AppUser user) async {
    final l10n = ref.read(l10nProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;

    final updated = await showEditProfileSheet(
      context,
      user: user,
      repo: repo,
      l10n: l10n,
    );
    if (updated && mounted) {
      AppSnackBar.instance.showSuccess(l10n.profileUpdatedSnack);
    }
  }

  Future<void> _toggleBiometrics(AppUser user, bool enable) async {
    final l10n = ref.read(l10nProvider);
    final ctrl = ref.read(biometricControllerProvider.notifier);
    setState(() => _biometricBusy = true);
    try {
      if (enable) {
        final ok = await ctrl.enableForUser(
          user,
          reason: l10n.biometricEnableReason,
        );
        if (ok) {
          AppSnackBar.instance.showSuccess(l10n.biometricEnabledSnack);
        } else {
          AppSnackBar.instance.showWarning(l10n.biometricEnableFailedSnack);
        }
      } else {
        await ctrl.disable();
        AppSnackBar.instance.showInfo(l10n.biometricDisabledSnack);
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _pickProfilePhoto() async {
    final l10n = ref.read(l10nProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _uploadingAvatar = true);
      await repo.updateProfilePhoto(bytes: bytes);
      AppSnackBar.instance.showSuccess(l10n.profilePhotoUpdatedSnack);
    } catch (e) {
      AppSnackBar.instance.showError('$e');
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final pendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ??
            const <AppUser>[];
    final biometric = ref.watch(biometricControllerProvider);
    final biometricEnabled = biometric.isEnabledFor(user?.uid);
    final poianaLifts = ref.watch(poianaLiftsStatusProvider);
    final offlineMapState = ref.watch(offlineMapControllerProvider);
    final trackingState = ref.watch(trackingControllerProvider);
    final campOwnTracksCount = bundle != null
        ? bundle.gpxTracks
            .where((t) => user == null || t.instructorUid == user.uid)
            .length
        : 0;
    final campTrackIds = bundle != null
        ? bundle.gpxTracks.map((t) => t.id).toSet()
        : const <String>{};
    final soloUniqueCount = trackingState.personalGpxTracks
        .where((t) => !campTrackIds.contains(t.id))
        .length;
    final gpxSavedCount = campOwnTracksCount + soloUniqueCount;
    final todayIso = todayLiftVerificationIso();
    final confirmedLiftsToday =
        poianaLifts.where((l) => l.verifiedDay == todayIso).length;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveContentContainer(
          maxWidth: ScreenBreakpoints.feedMaxWidth,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              14,
              10,
              14,
              AppTheme.dockClearance(context, extra: 20),
            ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
              child: Text(
                l10n.tabSettings,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            if (user != null)
              SettingsProfileCard(
                user: user,
                l10n: l10n,
                uploadingAvatar: _uploadingAvatar,
                onPickPhoto: _pickProfilePhoto,
                onEditProfile: () => _openEditProfileSheet(user),
              ),
            const SizedBox(height: 12),
            if (user != null && pendingRequests.isNotEmpty) ...[
              PendingRequestsCard(
                key: const Key('settings_pending_requests_card'),
                requests: pendingRequests,
                actor: user,
                onOpenCamp: (campId) => context.push('/camps/$campId'),
              ),
              const SizedBox(height: 12),
            ],
            SettingsPreferencesCard(
              l10n: l10n,
              themeMode: themeMode,
              onDarkModeChanged: (val) {
                ref.read(themeModeProvider.notifier).setDark(val);
              },
              user: user,
              biometricSupported: biometric.isSupported,
              biometricEnabled: biometricEnabled,
              biometricBusy: _biometricBusy,
              onToggleBiometrics: (val) {
                if (user != null) _toggleBiometrics(user, val);
              },
            ),
            if (user != null) ...[
              const SizedBox(height: 12),
              SettingsSlopeCard(
                l10n: l10n,
                confirmedTodayCount: confirmedLiftsToday,
                totalLiftsCount: poianaLifts.length,
                onOpenLiftPoints: () => context.push('/settings/lift-points'),
                offlineMapState: offlineMapState,
                onOpenOfflineMap: () => showOfflineMapSheet(context),
                gpxDraftsCount: trackingState.pendingDrafts.length,
                gpxSavedCount: gpxSavedCount,
                onOpenGpxHistory: () => context.push('/settings/gpx-history'),
              ),
            ],
            if (user != null && user.canApproveInstructors) ...[
              const SizedBox(height: 12),
              SettingsAdminCard(
                user: user,
                l10n: l10n,
                onImportExcel: () => showImportExcelCampsDialog(
                  context,
                  ref,
                  creator: user,
                ),
                onManageUsers: () => context.push('/settings/users'),
              ),
            ],
            const SizedBox(height: 12),
            SettingsAccountActionsCard(
              l10n: l10n,
              campName: bundle?.camp.name,
              user: user,
              biometricEnabled: biometricEnabled,
              onChangeCamp: () => context.go('/camps'),
              onLockBiometric: () {
                if (user != null) {
                  ref.read(biometricControllerProvider.notifier).lockNow(user);
                }
              },
              onSignOut: () => signOutAll(ref),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
