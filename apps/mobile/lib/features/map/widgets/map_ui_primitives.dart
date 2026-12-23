import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';

/// Compact square floating action icon button used along the top-right map edge.
class MapIconFab extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool active;
  final int badgeCount;
  final Color surfaceColor;
  final Color borderColor;
  final VoidCallback onTap;

  const MapIconFab({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.active,
    this.badgeCount = 0,
    required this.surfaceColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? AppTheme.sprucePrimary : surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: active ? AppTheme.sprucePrimary : borderColor,
          ),
        ),
        elevation: 2,
        shadowColor: const Color(0x28000000),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Center(
              child: Badge(
                isLabelVisible: badgeCount > 0,
                backgroundColor: active ? Colors.white : AppTheme.sprucePrimary,
                textColor: active ? AppTheme.sprucePrimary : Colors.white,
                label: Text('$badgeCount'),
                child: Icon(
                  icon,
                  size: 20,
                  color: active ? Colors.white : AppTheme.sprucePrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact metadata chip used inside instructor pin and GPX tracks sheets.
class MapMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const MapMetaChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.sprucePrimary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.sprucePrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact selectable alert-type tile inside the alerts composer modal.
class CompactAlertRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const CompactAlertRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: color.withValues(alpha: 0.16),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

/// Selectable student radio row inside the alert participant picker.
class AlertStudentOption extends StatelessWidget {
  final Participant participant;
  final bool selected;
  final Color accent;
  final bool isOwnGroup;
  final VoidCallback onTap;

  const AlertStudentOption({
    super.key,
    required this.participant,
    required this.selected,
    required this.accent,
    required this.isOwnGroup,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? accent.withValues(alpha: 0.12)
            : Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? accent : const Color(0xFFD5E0E5),
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          onTap: onTap,
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? accent : AppTheme.sprucePrimary,
            size: 20,
          ),
          title: Text(
            participant.fullName,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: !isOwnGroup && participant.currentGroupName != null
              ? Text(
                  participant.currentGroupName!,
                  style: const TextStyle(fontSize: 11.5),
                )
              : (participant.phone != null && participant.phone!.isNotEmpty
                  ? Text(
                      participant.phone!,
                      style: const TextStyle(fontSize: 11.5),
                    )
                  : null),
        ),
      ),
    );
  }
}
