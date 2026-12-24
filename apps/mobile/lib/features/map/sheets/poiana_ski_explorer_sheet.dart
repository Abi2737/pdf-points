import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/logic/poiana_geo_corridors.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/poiana_ski_map_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/poiana_ski_overlay_layer.dart';

/// Opens the interactive "Pârtii, Instalații & Repere" selector sheet so
/// instructors can highlight & zoom straight to any Poiana Brașov piste,
/// ski lift (`A`–`J`), or meeting point.
Future<void> showPoianaSkiExplorerSheet({
  required BuildContext context,
  required PoianaSkiMapData data,
  required List<LiftDefinition> liftCatalog,
  required PoianaMapSelection? currentSelection,
  required AppLocalizations l10n,
  required ValueChanged<PoianaMapSelection?> onSelected,
}) {
  return WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        topBarTitle: Text(
          l10n.mapSkiExplorerTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        isTopBarLayerAlwaysVisible: true,
        trailingNavBarWidget: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetCtx).pop(),
        ),
        child: _SkiExplorerBody(
          data: data,
          liftCatalog: liftCatalog,
          currentSelection: currentSelection,
          l10n: l10n,
          onPick: (sel) {
            Navigator.of(sheetCtx).pop();
            onSelected(sel);
          },
        ),
      ),
    ],
  );
}

class _SkiExplorerBody extends StatefulWidget {
  final PoianaSkiMapData data;
  final List<LiftDefinition> liftCatalog;
  final PoianaMapSelection? currentSelection;
  final AppLocalizations l10n;
  final ValueChanged<PoianaMapSelection?> onPick;

  const _SkiExplorerBody({
    required this.data,
    required this.liftCatalog,
    required this.currentSelection,
    required this.l10n,
    required this.onPick,
  });

  @override
  State<_SkiExplorerBody> createState() => _SkiExplorerBodyState();
}

class _SkiExplorerBodyState extends State<_SkiExplorerBody> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = switch (widget.currentSelection?.kind) {
      PoianaSelectionKind.lift => 1,
      PoianaSelectionKind.landmark => 2,
      _ => 0,
    };
  }

  int? _pointsForLift(String liftId) {
    final found = widget.liftCatalog.where((l) => l.id == liftId).firstOrNull;
    return found?.defaultPoints;
  }

  String _diffLabel(PisteDifficulty diff) => switch (diff) {
        PisteDifficulty.blue => widget.l10n.mapPisteDiffBlue,
        PisteDifficulty.red => widget.l10n.mapPisteDiffRed,
        PisteDifficulty.black => widget.l10n.mapPisteDiffBlack,
      };

  String _liftKindLabel(PoianaLiftKind kind) => switch (kind) {
        PoianaLiftKind.cableCar => widget.l10n.mapLiftKindCableCar,
        PoianaLiftKind.gondola => widget.l10n.mapLiftKindGondola,
        PoianaLiftKind.chairLift => widget.l10n.mapLiftKindChair,
        PoianaLiftKind.platter => widget.l10n.mapLiftKindPlatter,
      };

  String _landmarkSubtitle(PoianaLandmark lm) => switch (lm.kind) {
        PoianaLandmarkKind.parking => widget.l10n.mapLandmarkParkingHint,
        PoianaLandmarkKind.rescue => widget.l10n.mapLandmarkRescueHint,
        PoianaLandmarkKind.peak => widget.l10n.mapLandmarkPeakHint,
        _ => widget.l10n.mapLandmarkMeetingPoint,
      };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final l10n = widget.l10n;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment<int>(
                value: 0,
                label: Text(
                  '${l10n.mapExplorerTabPistes} (${widget.data.pistes.length})',
                  key: const Key('explorer_tab_pistes'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text(
                  '${l10n.mapExplorerTabLifts} (${widget.data.lifts.length})',
                  key: const Key('explorer_tab_lifts'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment<int>(
                value: 2,
                label: Text(
                  '${l10n.mapExplorerTabLandmarks} (${widget.data.landmarks.length})',
                  key: const Key('explorer_tab_landmarks'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {_tabIndex},
            onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
          ),
          if (widget.currentSelection != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('explorer_clear_selection_btn'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => widget.onPick(null),
                icon: const Icon(Icons.layers_clear_rounded, size: 16),
                label: Text(l10n.mapClearSelectionTooltip),
              ),
            ),
          ] else
            const SizedBox(height: 10),
          if (_tabIndex == 0)
            ...widget.data.pistes.map((p) {
              final selected =
                  widget.currentSelection == PoianaMapSelection.piste(p.id);
              final dotColor = PoianaSkiOverlayLayer.pisteColor(
                p.difficulty,
                isDark: isDark,
              );
              final isBlack = p.difficulty == PisteDifficulty.black;
              final kmStr = p.lengthM >= 1000
                  ? '${(p.lengthM / 1000).toStringAsFixed(1)} km'
                  : '${p.lengthM} m';
              return _ExplorerRowTile(
                key: Key('explorer_piste_${p.id}'),
                selected: selected,
                leading: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: dotColor.withValues(alpha: isBlack ? 0.16 : 0.14),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isDark && isBlack
                          ? const Color(0xFF0B0F14)
                          : dotColor,
                      shape: BoxShape.circle,
                      border: isDark && isBlack
                          ? Border.all(color: Colors.white70, width: 1.2)
                          : null,
                    ),
                  ),
                ),
                title: p.name,
                subtitle: '${_diffLabel(p.difficulty)} · $kmStr · ${p.verticalDropM} m↓',
                trailingIcon: selected
                    ? Icon(Icons.check_circle_rounded, color: primary, size: 20)
                    : const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: () => widget.onPick(PoianaMapSelection.piste(p.id)),
              );
            })
          else if (_tabIndex == 1)
            ...widget.data.lifts.map((l) {
              final selected =
                  widget.currentSelection == PoianaMapSelection.lift(l.id);
              final pts = _pointsForLift(l.id);
              final ptsBadge = pts != null ? ' · $pts ${l10n.ptsUnit}' : '';
              return _ExplorerRowTile(
                key: Key('explorer_lift_${l.id}'),
                selected: selected,
                leading: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: AppTheme.sprucePrimary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    l.code,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                title: '${l.name} (${l.code})',
                subtitle: '${_liftKindLabel(l.kind)}$ptsBadge',
                trailingIcon: selected
                    ? Icon(Icons.check_circle_rounded, color: primary, size: 20)
                    : const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: () => widget.onPick(PoianaMapSelection.lift(l.id)),
              );
            })
          else
            ...widget.data.landmarks.map((lm) {
              final selected =
                  widget.currentSelection == PoianaMapSelection.landmark(lm.id);
              final (icon, color) = switch (lm.kind) {
                PoianaLandmarkKind.chalet => (
                    Icons.cabin_rounded,
                    const Color(0xFFD97706),
                  ),
                PoianaLandmarkKind.lake => (
                    Icons.water_rounded,
                    const Color(0xFF0284C7),
                  ),
                PoianaLandmarkKind.rescue => (
                    Icons.medical_services_rounded,
                    AppTheme.crimson,
                  ),
                PoianaLandmarkKind.parking => (
                    Icons.directions_bus_rounded,
                    AppTheme.sprucePrimary,
                  ),
                PoianaLandmarkKind.peak => (
                    Icons.landscape_rounded,
                    AppTheme.sprucePrimary,
                  ),
              };
              return _ExplorerRowTile(
                key: Key('explorer_landmark_${lm.id}'),
                selected: selected,
                leading: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                title: lm.name,
                subtitle: _landmarkSubtitle(lm),
                trailingIcon: selected
                    ? Icon(Icons.check_circle_rounded, color: primary, size: 20)
                    : const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: () => widget.onPick(PoianaMapSelection.landmark(lm.id)),
              );
            }),
        ],
      ),
    );
  }
}

class _ExplorerRowTile extends StatelessWidget {
  final bool selected;
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget trailingIcon;
  final VoidCallback onTap;

  const _ExplorerRowTile({
    super.key,
    required this.selected,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailingIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? primary.withValues(alpha: 0.12)
            : Theme.of(context).colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.68),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trailingIcon,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
