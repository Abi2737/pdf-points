import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _adminBusy = false;

  Future<void> _openImportExcelDialog(AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    bool shiftTo2027 = true;
    bool emptyCamp = true;
    bool importing = false;
    final rawFiles = <({String name, List<int> bytes})>[];
    List<ParsedExcelCamp> parsedCamps = const [];
    List<String> parseErrors = const [];

    void reparse() {
      final nextCamps = <ParsedExcelCamp>[];
      final nextErrors = <String>[];
      for (final f in rawFiles) {
        try {
          nextCamps.add(ExcelCampParser.parse(
            bytes: f.bytes is Uint8List
                ? f.bytes as Uint8List
                : Uint8List.fromList(f.bytes),
            fileName: f.name,
            targetYear: shiftTo2027 ? 2027 : null,
            importExistingPoints: !emptyCamp,
          ));
        } catch (e) {
          nextErrors.add('${f.name}: $e');
        }
      }
      parsedCamps = nextCamps;
      parseErrors = nextErrors;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: !importing,
      builder: (dCtx) {
        return StatefulBuilder(
          builder: (dCtx, setDialogState) {
            return AlertDialog(
              title: Text(
                s.isRo
                    ? 'Importă tabere din Excel (.xlsx)'
                    : 'Import Camps from Excel (.xlsx)',
              ),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.isRo
                            ? 'Fișierele sunt procesate local pe dispozitiv și salvate direct în Firestore-ul tău privat, cu cod de invitație și dată de expirare automate.'
                            : 'Files are parsed locally on your device and saved directly to your private Firestore with expiring camp invite codes.',
                        style: Theme.of(dCtx).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: shiftTo2027,
                        onChanged: importing
                            ? null
                            : (v) {
                                setDialogState(() {
                                  shiftTo2027 = v ?? true;
                                  reparse();
                                });
                              },
                        title: Text(
                          s.isRo
                              ? 'Mută automat datele pe 2027'
                              : 'Automatically shift dates to 2027',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: emptyCamp,
                        onChanged: importing
                            ? null
                            : (v) {
                                setDialogState(() {
                                  emptyCamp = v ?? true;
                                  reparse();
                                });
                              },
                        title: Text(
                          s.isRo
                              ? 'Tabără goală (participanți, avansuri, cartele — fără punctele vechi)'
                              : 'Empty camp (students, deposits, cards — skip old points)',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('pick_excel_files_btn'),
                        onPressed: importing
                            ? null
                            : () async {
                                final result = await FilePicker.pickFiles(
                                  allowMultiple: true,
                                  type: FileType.custom,
                                  allowedExtensions: const ['xlsx'],
                                  withData: true,
                                );
                                if (result == null) return;
                                setDialogState(() {
                                  rawFiles.clear();
                                  for (final file in result.files) {
                                    if (file.bytes != null) {
                                      rawFiles.add((
                                        name: file.name,
                                        bytes: file.bytes!,
                                      ));
                                    }
                                  }
                                  reparse();
                                });
                              },
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          rawFiles.isEmpty
                              ? (s.isRo
                                  ? 'Alege fișiere .xlsx (poți selecta mai multe)'
                                  : 'Choose .xlsx files (multi-select)')
                              : (s.isRo
                                  ? 'Schimbă fișierele (${rawFiles.length} selectate)'
                                  : 'Change files (${rawFiles.length} selected)'),
                        ),
                      ),
                      if (parsedCamps.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ...parsedCamps.map((pc) {
                          final expDate =
                              pc.inviteExpiresAt.toIso8601String().substring(0, 10);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.sprucePrimary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pc.camp.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.isRo
                                      ? '${pc.studentCount} elevi · ${pc.cards.length} cartele · ${pc.liftEvents.length} urcări'
                                      : '${pc.studentCount} students · ${pc.cards.length} cards · ${pc.liftEvents.length} lifts',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  s.isRo
                                      ? 'Cod: ${pc.camp.joinCode} (expiră $expDate)'
                                      : 'Code: ${pc.camp.joinCode} (expires $expDate)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.sprucePrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      if (parseErrors.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ...parseErrors.map(
                          (err) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              err,
                              style: const TextStyle(
                                color: AppTheme.crimson,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: importing ? null : () => Navigator.of(dCtx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton.icon(
                  key: const Key('confirm_import_excel_btn'),
                  onPressed: (importing || parsedCamps.isEmpty)
                      ? null
                      : () async {
                          setDialogState(() => importing = true);
                          try {
                            final repo = ref.read(campRepositoryProvider);
                            for (final pc in parsedCamps) {
                              await repo.importExcelCamp(
                                parsed: pc,
                                adminUser: adminUser,
                              );
                            }
                            if (dCtx.mounted) Navigator.of(dCtx).pop();
                            if (mounted) {
                              ref.read(activeCampIdProvider.notifier).state = null;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 5),
                                  content: Text(
                                    s.isRo
                                        ? 'Am importat ${parsedCamps.length} tabere în Firestore ✓'
                                        : 'Imported ${parsedCamps.length} camps into Firestore ✓',
                                  ),
                                ),
                              );
                              context.go('/home');
                            }
                          } catch (e) {
                            setDialogState(() {
                              importing = false;
                              parseErrors = [...parseErrors, '$e'];
                            });
                          }
                        },
                  icon: importing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    s.isRo
                        ? 'Importă (${parsedCamps.length})'
                        : 'Import (${parsedCamps.length})',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openManageUsersSheet(AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    setState(() => _adminBusy = true);
    List<AppUser> users;
    try {
      users = await ref.read(campRepositoryProvider).listAllUsers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _adminBusy = false);
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Text(
                        s.isRo
                            ? 'Instructori & Aprobări conturi (${users.length})'
                            : 'Instructors & Account Approvals (${users.length})',
                        style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final isSelf = u.uid == adminUser.uid;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: u.active
                                  ? AppTheme.sprucePrimary
                                  : AppTheme.amber,
                              foregroundColor: Colors.white,
                              child: Text(
                                u.firstName.isNotEmpty
                                    ? u.firstName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (u.active
                                            ? AppTheme.sprucePrimary
                                            : AppTheme.amber)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    u.role == UserRole.admin
                                        ? 'ADMIN'
                                        : (u.active
                                            ? (s.isRo ? 'ACTIV' : 'ACTIVE')
                                            : (s.isRo ? 'ÎN AȘTEPTARE' : 'PENDING')),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: u.active
                                          ? AppTheme.sprucePrimary
                                          : AppTheme.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              u.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: isSelf
                                ? null
                                : u.active
                                    ? TextButton(
                                        onPressed: () async {
                                          final ok = await showDialog<bool>(
                                            context: sheetCtx,
                                            builder: (cCtx) => AlertDialog(
                                              title: Text(
                                                s.isRo
                                                    ? 'Dezactivezi contul?'
                                                    : 'Deactivate account?',
                                              ),
                                              content: Text(
                                                s.isRo
                                                    ? '${u.fullName} nu va mai putea accesa taberele până la reactivare.'
                                                    : '${u.fullName} will lose access to camps until reactivated.',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(cCtx).pop(false),
                                                  child: Text(s.cancel),
                                                ),
                                                FilledButton(
                                                  style: FilledButton.styleFrom(
                                                    backgroundColor: AppTheme.crimson,
                                                  ),
                                                  onPressed: () =>
                                                      Navigator.of(cCtx).pop(true),
                                                  child: Text(
                                                    s.isRo
                                                        ? 'Dezactivează'
                                                        : 'Deactivate',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (ok != true) return;
                                          await ref
                                              .read(campRepositoryProvider)
                                              .setUserActiveStatus(
                                                uid: u.uid,
                                                active: false,
                                              );
                                          setSheetState(() {
                                            users[idx] = u.copyWith(active: false);
                                          });
                                        },
                                        child: Text(
                                          s.isRo ? 'Dezactivează' : 'Disable',
                                          style: const TextStyle(
                                            color: AppTheme.crimson,
                                          ),
                                        ),
                                      )
                                    : FilledButton(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                        ),
                                        onPressed: () async {
                                          await ref
                                              .read(campRepositoryProvider)
                                              .setUserActiveStatus(
                                                uid: u.uid,
                                                active: true,
                                              );
                                          setSheetState(() {
                                            users[idx] = u.copyWith(active: true);
                                          });
                                        },
                                        child: Text(s.isRo ? 'Aprobă' : 'Approve'),
                                      ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickProfilePhoto() async {
    final s = ref.read(stringsProvider);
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo ? 'Poza de profil a fost actualizată ✓' : 'Profile photo updated ✓',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(s.tabSettings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                leading: GestureDetector(
                  onTap: _uploadingAvatar ? null : _pickProfilePhoto,
                  child: Stack(
                    children: [
                      ClipOval(
                        child: AppPhotoView(
                          photoUrl: user.photoUrl,
                          width: 52,
                          height: 52,
                          fallback: CircleAvatar(
                            radius: 26,
                            backgroundColor: AppTheme.sprucePrimary,
                            foregroundColor: Colors.white,
                            child: Text(
                              user.firstName.isNotEmpty
                                  ? user.firstName[0].toUpperCase()
                                  : 'I',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppTheme.sprucePrimary,
                            shape: BoxShape.circle,
                          ),
                          child: _uploadingAvatar
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.fullName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (user.role == UserRole.admin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.sprucePrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.sprucePrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.email),
                    const SizedBox(height: 2),
                    Text(
                      s.changeProfilePhoto,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                  ],
                ),
                onTap: _uploadingAvatar ? null : _pickProfilePhoto,
              ),
            ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: Text(s.language),
                  trailing: SegmentedButton<AppLang>(
                    segments: const [
                      ButtonSegment(value: AppLang.ro, label: Text('RO')),
                      ButtonSegment(value: AppLang.en, label: Text('EN')),
                    ],
                    selected: {lang},
                    onSelectionChanged: (set) {
                      ref.read(appLangProvider.notifier).setLang(set.first);
                    },
                    showSelectedIcon: false,
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(s.darkMode),
                  subtitle: Text(s.darkModeSub),
                  value: themeMode == ThemeMode.dark,
                  onChanged: (val) {
                    ref.read(themeModeProvider.notifier).setDark(val);
                  },
                ),
              ],
            ),
          ),
          if (user != null && user.role == UserRole.admin) ...[
            const SizedBox(height: 14),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      s.isRo ? 'Admin Firebase (v2)' : 'Firebase Admin (v2)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                  ),
                  ListTile(
                    key: const Key('admin_import_excel_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.table_view_rounded,
                      color: AppTheme.sprucePrimary,
                    ),
                    title: Text(
                      s.isRo
                          ? 'Importă tabere din Excel (.xlsx)'
                          : 'Import camps from Excel (.xlsx)',
                    ),
                    subtitle: Text(
                      s.isRo
                          ? 'Încarcă unul sau mai multe fișiere .xlsx pe 2027 direct în Firestore'
                          : 'Upload one or more .xlsx files for 2027 directly to Firestore',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openImportExcelDialog(user),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('admin_manage_users_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.manage_accounts_rounded,
                      color: AppTheme.sprucePrimary,
                    ),
                    title: Text(
                      s.isRo
                          ? 'Instructori & Aprobări conturi'
                          : 'Instructors & Account Approvals',
                    ),
                    subtitle: Text(
                      s.isRo
                          ? 'Aprobă conturile în așteptare sau dezactivează accesul'
                          : 'Approve pending instructor accounts or revoke access',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: _adminBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openManageUsersSheet(user),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                if (bundle != null) ...[
                  ListTile(
                    leading: const Icon(Icons.swap_horiz_rounded),
                    title: Text(s.changeCamp),
                    subtitle: Text(bundle.camp.name),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ref.read(activeCampIdProvider.notifier).state = null;
                      context.go('/home');
                    },
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppTheme.crimson),
                  title: Text(
                    s.logout,
                    style: const TextStyle(
                      color: AppTheme.crimson,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => signOutAll(ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
