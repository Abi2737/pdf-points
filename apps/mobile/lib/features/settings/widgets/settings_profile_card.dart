import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'active_user_card.dart';

class SettingsProfileCard extends StatelessWidget {
  final AppUser user;
  final AppLocalizations l10n;
  final bool uploadingAvatar;
  final VoidCallback onPickPhoto;
  final VoidCallback onEditProfile;

  const SettingsProfileCard({
    super.key,
    required this.user,
    required this.l10n,
    required this.uploadingAvatar,
    required this.onPickPhoto,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      decoration: AppTheme.cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 8,
          ),
          leading: GestureDetector(
            onTap: uploadingAvatar ? null : onPickPhoto,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppPhotoView(
                    photoUrl: user.photoUrl,
                    width: 50,
                    height: 50,
                    fallback: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        gradient: AppTheme.headerGradient,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.firstName.isNotEmpty
                            ? user.firstName[0].toUpperCase()
                            : 'I',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: uploadingAvatar
                        ? SizedBox(
                            width: 11,
                            height: 11,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: onPrimary,
                            ),
                          )
                        : Icon(
                            Icons.camera_alt_rounded,
                            size: 11,
                            color: onPrimary,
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              if (user.isAdmin || user.isCampManager) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    userRoleBadgeLabel(user.role, l10n),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.email,
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              if (user.phone != null && user.phone!.trim().isNotEmpty)
                Text(
                  user.phone!,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              const SizedBox(height: 2),
              Text(
                l10n.changeProfilePhoto,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
          trailing: IconButton(
            key: const Key('edit_profile_btn'),
            tooltip: l10n.editNameAndPhoneTooltip,
            icon: Icon(Icons.edit_outlined, color: primary, size: 20),
            onPressed: onEditProfile,
          ),
          onTap: uploadingAvatar ? null : onPickPhoto,
        ),
      ),
    );
  }
}
