import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Single option inside an [AlpineDropdownField].
class AlpineDropdownItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const AlpineDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

class _DropdownPickResult<T> {
  final T value;
  const _DropdownPickResult(this.value);
}

/// Alpine Glass Crisp dropdown selector:
/// - Matches `TextField` / `InputDecorationTheme` geometry & colors identically.
/// - Opens an anchored, rounded floating menu card matching the field's exact
///   width (never an edge-to-edge unstyled Material slab inside modals), with
///   soft elevation, subtle hairline border, active highlight, and check icon.
class AlpineDropdownField<T> extends StatefulWidget {
  final T value;
  final List<AlpineDropdownItem<T>> items;
  final ValueChanged<T> onChanged;
  final String labelText;
  final IconData? prefixIcon;
  final bool isDense;
  final bool enabled;

  const AlpineDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.labelText,
    this.prefixIcon,
    this.isDense = false,
    this.enabled = true,
  });

  @override
  State<AlpineDropdownField<T>> createState() => _AlpineDropdownFieldState<T>();
}

class _AlpineDropdownFieldState<T> extends State<AlpineDropdownField<T>> {
  final GlobalKey _fieldKey = GlobalKey();
  bool _isOpen = false;

  AlpineDropdownItem<T>? get _selectedItem {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return widget.items.isNotEmpty ? widget.items.first : null;
  }

  Future<void> _openMenu() async {
    if (!widget.enabled || widget.items.isEmpty) return;

    final renderBox =
        _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final fieldOffset = renderBox.localToGlobal(Offset.zero);
    final fieldRect = fieldOffset & renderBox.size;

    setState(() => _isOpen = true);
    final picked = await Navigator.of(context, rootNavigator: true)
        .push<_DropdownPickResult<T>>(
          _AlpineDropdownPopupRoute<T>(
            fieldRect: fieldRect,
            items: widget.items,
            selectedValue: widget.value,
          ),
        );
    if (mounted) {
      setState(() => _isOpen = false);
      if (picked != null) {
        widget.onChanged(picked.value);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final selected = _selectedItem;

    return InkWell(
      key: _fieldKey,
      onTap: widget.enabled ? _openMenu : null,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InputDecorator(
        isFocused: _isOpen,
        decoration: InputDecoration(
          labelText: widget.labelText,
          isDense: widget.isDense,
          prefixIcon: widget.prefixIcon != null
              ? Icon(widget.prefixIcon, size: 20)
              : null,
          suffixIcon: AnimatedRotation(
            turns: _isOpen ? 0.5 : 0.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _isOpen ? primary : muted,
            ),
          ),
        ),
        child: Row(
          children: [
            if (selected?.icon != null) ...[
              Icon(selected!.icon, size: 18, color: primary),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                selected?.label ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: widget.isDense ? 14 : 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlpineDropdownPopupRoute<T> extends PopupRoute<_DropdownPickResult<T>> {
  final Rect fieldRect;
  final List<AlpineDropdownItem<T>> items;
  final T selectedValue;

  _AlpineDropdownPopupRoute({
    required this.fieldRect,
    required this.items,
    required this.selectedValue,
  });

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.06);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 160);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;
    const edgeMargin = 12.0;
    const verticalGap = 6.0;

    final maxMenuWidth = (screen.width - edgeMargin * 2).clamp(160.0, 640.0);
    final menuWidth = fieldRect.width.clamp(160.0, maxMenuWidth);
    final left = fieldRect.left.clamp(
      edgeMargin,
      (screen.width - menuWidth - edgeMargin).clamp(edgeMargin, screen.width),
    );

    final spaceBelow =
        screen.height - padding.bottom - fieldRect.bottom - verticalGap - edgeMargin;
    final spaceAbove =
        fieldRect.top - padding.top - verticalGap - edgeMargin;
    final estimatedHeight = (items.length * 48.0 + 14.0).clamp(60.0, 320.0);
    final openAbove = spaceBelow < estimatedHeight && spaceAbove > spaceBelow;

    final availableHeight = (openAbove ? spaceAbove : spaceBelow)
        .clamp(120.0, 320.0);
    final top = openAbove
        ? (fieldRect.top - verticalGap - estimatedHeight.clamp(0.0, availableHeight))
            .clamp(padding.top + edgeMargin, screen.height)
        : fieldRect.bottom + verticalGap;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final surface = AppTheme.surfaceColor(context);
    final border = AppTheme.subtleBorder(context);

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: menuWidth,
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              alignment: openAbove ? Alignment.bottomCenter : Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxHeight: availableHeight),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : border,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? const Color(0x88000000)
                            : const Color(0x220F2D2A),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in items) ...[
                            _AlpineDropdownOptionTile<T>(
                              item: item,
                              isSelected: item.value == selectedValue,
                              primary: primary,
                              muted: muted,
                              onTap: () => Navigator.of(context).pop(
                                _DropdownPickResult<T>(item.value),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlpineDropdownOptionTile<T> extends StatelessWidget {
  final AlpineDropdownItem<T> item;
  final bool isSelected;
  final Color primary;
  final Color muted;
  final VoidCallback onTap;

  const _AlpineDropdownOptionTile({
    required this.item,
    required this.isSelected,
    required this.primary,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isSelected
        ? primary
        : Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Material(
        color: isSelected
            ? primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                if (item.icon != null) ...[
                  Icon(
                    item.icon,
                    size: 18,
                    color: isSelected ? primary : muted,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      if (item.subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          item.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: primary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
