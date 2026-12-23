import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../l10n/generated/app_localizations.dart';

class CreateGroupPromptCard extends StatelessWidget {
  final AppLocalizations l10n;
  final VoidCallback onCreateGroup;

  const CreateGroupPromptCard({
    super.key,
    required this.l10n,
    required this.onCreateGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.noGroupYetTitle,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('create_my_group_btn'),
            onPressed: onCreateGroup,
            icon: const Icon(Icons.group_add_rounded),
            label: Text(l10n.createMyGroup),
          ),
        ],
      ),
    );
  }
}

class GroupPhotoBanner extends StatelessWidget {
  final String photoUrl;
  final AppLocalizations l10n;
  final VoidCallback? onTap;

  const GroupPhotoBanner({
    super.key,
    required this.photoUrl,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 118,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppPhotoView(
                photoUrl: photoUrl,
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
                        l10n.changeGroupPhoto,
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
    );
  }
}

class EmptyGroupStudentsCard extends StatelessWidget {
  final AppLocalizations l10n;

  const EmptyGroupStudentsCard({
    super.key,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(context),
      child: Text(
        l10n.noStudentsInGroupHint,
        style: theme.textTheme.bodyMedium?.copyWith(color: muted),
      ),
    );
  }
}
