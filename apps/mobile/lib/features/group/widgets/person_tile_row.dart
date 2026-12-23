import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import 'person_lift_icons_wrap.dart';

class PersonTileRow extends StatelessWidget {
  final Participant person;
  final String? photoUrl;
  final String? subtitle;
  final List<LiftEvent> dayLifts;
  final String categoryBadge;
  final int pointsToday;
  final double ronToday;
  final String ptsUnit;
  final bool isInstructor;
  final Widget? statusBadge;
  final VoidCallback? onCall;
  final VoidCallback onTap;

  const PersonTileRow({
    super.key,
    required this.person,
    this.photoUrl,
    this.subtitle,
    this.dayLifts = const [],
    required this.categoryBadge,
    required this.pointsToday,
    required this.ronToday,
    required this.ptsUnit,
    this.isInstructor = false,
    this.statusBadge,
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            person.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (statusBadge != null) ...[
                          const SizedBox(width: 6),
                          statusBadge!,
                        ],
                      ],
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
                    if (dayLifts.isNotEmpty) ...[
                      SizedBox(
                        height: (subtitle != null && subtitle!.isNotEmpty)
                            ? 4
                            : 3,
                      ),
                      PersonLiftIconsWrap(
                        personId: person.id,
                        events: dayLifts,
                      ),
                    ],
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
