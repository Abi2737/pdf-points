import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/lift_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../controllers/add_lift_state.dart';
import 'edit_lift_points_dialog.dart';

/// PAGE 0: Compact Thumb-First Select Lift (Variant B — radio list on top, 4 colorful tabs at bottom)
WoltModalSheetPage buildAddLiftStep1SelectLiftPage({
  required BuildContext modalContext,
  required WidgetRef ref,
  required AddLiftState state,
  required ValueNotifier<int> pageIndexNotifier,
  required AppLocalizations l10n,
}) {
  return WoltModalSheetPage(
    isTopBarLayerAlwaysVisible: true,
    hasSabGradient: false,
    topBarTitle: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.selectLift,
          style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(
          '${l10n.step1Of2Label} · ${CampLogic.formatIsoDateDisplay(state.day)}',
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
    stickyActionBar: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final accent = state.mode == LiftPricingMode.points
            ? AppTheme.colorForLiftType(state.selectedCategory)
            : AppTheme.emerald;
        return AppModalFooterBar(
          child: FilledButton.icon(
            key: const Key('add_lift_next_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
            ),
            onPressed: () {
              if (state.mode == LiftPricingMode.directRon) {
                final lname = state.customLiftCtrl.text.trim();
                final cost = double.tryParse(
                        state.costRonCtrl.text.trim().replaceAll(',', '.')) ??
                    0;
                if (lname.isEmpty || cost <= 0) {
                  ScaffoldMessenger.of(modalContext).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(l10n.enterLiftAndCostError),
                    ),
                  );
                  return;
                }
              }
              state.persist();
              pageIndexNotifier.value = 1;
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: Text(l10n.next),
          ),
        );
      },
    ),
    child: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final theme = Theme.of(ctx);
        final camp = state.bundle.camp;
        final cat = state.selectedCategory;
        final liftsInCat = state.liftsForCategory(cat);

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            AppModalFooterBar.contentBottomPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (camp.isSkiTouring) ...[
                SegmentedButton<LiftPricingMode>(
                  segments: [
                    ButtonSegment(
                      value: LiftPricingMode.points,
                      label: Text(l10n.pointsPoiana),
                      icon: const Icon(Icons.confirmation_number_outlined),
                    ),
                    ButtonSegment(
                      value: LiftPricingMode.directRon,
                      label: Text(l10n.otherResortRon),
                      icon: const Icon(Icons.payments_outlined),
                    ),
                  ],
                  selected: {state.mode},
                  onSelectionChanged: (set) => state.setMode(set.first),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 12),
              ],
              if (state.mode == LiftPricingMode.points)
                Material(
                  color: AppTheme.spruceSeed.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: AppTheme.spruceSeed.withValues(alpha: 0.28),
                      width: 1.2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. Fixed-height lift list matching the tallest category (zero jump when switching tabs!)
                      SizedBox(
                        height: (state.maxLiftsPerCategory * 58.0)
                            .clamp(174.0, 348.0),
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: liftsInCat.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: AppTheme.spruceSeed.withValues(alpha: 0.14),
                          ),
                          itemBuilder: (_, idx) {
                            final lift = liftsInCat[idx];
                            final isSelected =
                                state.selectedLift?.id == lift.id;
                            final pts = state.effectivePoints(lift);
                            final todayIso = DateTime.now()
                                .toUtc()
                                .toIso8601String()
                                .substring(0, 10);
                            final verifiedToday = lift.verifiedDay == todayIso;
                            return ListTile(
                              key: Key('lift_option_${lift.id}'),
                              dense: !verifiedToday,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 1,
                              ),
                              selected: isSelected,
                              selectedTileColor:
                                  AppTheme.sprucePrimary.withValues(alpha: 0.14),
                              leading: Icon(
                                isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: isSelected
                                    ? AppTheme.sprucePrimary
                                    : theme.colorScheme.outline,
                              ),
                              title: Text(
                                lift.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              subtitle: !verifiedToday
                                  ? Text(
                                      l10n.liftUnverifiedTodayHint,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.amber
                                            .withValues(alpha: 0.9),
                                      ),
                                    )
                                  : null,
                              trailing: InkWell(
                                key: Key('edit_lift_pts_${lift.id}'),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  state.selectLift(lift);
                                  showEditLiftPointsDialog(
                                    modalContext,
                                    ref,
                                    state,
                                    lift,
                                    l10n,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.sprucePrimary
                                        : AppTheme.sprucePrimary
                                            .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$pts ${l10n.ptsUnit}',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: isSelected
                                              ? Colors.white
                                              : AppTheme.sprucePrimary,
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 5),
                                        const Icon(
                                          Icons.edit_rounded,
                                          size: 13,
                                          color: Colors.white,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              onTap: () => state.selectLift(lift),
                            );
                          },
                        ),
                      ),
                      // 2. Thumb-First 4 Lift Category Tabs AT THE BOTTOM (original spruce green!)
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.spruceSeed.withValues(alpha: 0.14),
                          border: const Border(
                            top: BorderSide(
                                color: AppTheme.sprucePrimary, width: 2),
                          ),
                        ),
                        child: Row(
                          children: kAddLiftCategories.map((c) {
                            final active = c == cat;
                            final iconPath = kLiftIcons[c]!;
                            return Expanded(
                              child: Material(
                                color: active
                                    ? AppTheme.sprucePrimary
                                    : Colors.transparent,
                                child: InkWell(
                                  key: Key('lift_cat_tab_${c.name}'),
                                  onTap: () => state.selectCategory(c),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 4,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          iconPath,
                                          height: 28,
                                          color: active
                                              ? Colors.white
                                              : AppTheme.sprucePrimary,
                                          errorBuilder: (_, __, ___) => Icon(
                                            Icons.tram_rounded,
                                            size: 24,
                                            color: active
                                                ? Colors.white
                                                : AppTheme.sprucePrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          addLiftCategoryLabel(c, l10n),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: active
                                                ? Colors.white
                                                : AppTheme.sprucePrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: state.locationCtrl,
                      decoration: InputDecoration(labelText: l10n.locationLabel),
                      onChanged: (_) => state.persist(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: state.customLiftCtrl,
                            decoration:
                                InputDecoration(labelText: l10n.liftNameLabel),
                            onChanged: (_) => state.persist(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: state.costRonCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                InputDecoration(labelText: l10n.costRonLabel),
                            onChanged: (_) => state.persist(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: state.paidDirectly,
                      onChanged: (v) => state.setPaidDirectly(v ?? false),
                      title: Text(
                        l10n.paidDirectlyLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    ),
  );
}
