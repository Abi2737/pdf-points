import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class DockNavItem {
  final String label;
  final Widget Function(bool active, Color color) iconBuilder;

  const DockNavItem({
    required this.label,
    required this.iconBuilder,
  });
}

class FloatingGlassDock extends StatelessWidget {
  final int selectedIndex;
  final List<DockNavItem> items;
  final ValueChanged<int> onSelected;

  const FloatingGlassDock({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = AppTheme.accentPrimary(context);
    final inactiveColor = isDark
        ? const Color(0xFF7E9C9A)
        : const Color(0xFF6B8280);
    final dockBg = isDark
        ? const Color(0xEB152323)
        : const Color(0xEAFFFFFF);
    final dockBorder = isDark
        ? const Color(0x1EFFFFFF)
        : const Color(0x1F194D49);
    final activeFill = activeColor.withValues(alpha: isDark ? 0.16 : 0.11);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              key: const Key('floating_nav_dock'),
              height: AppTheme.floatingDockHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? const Color(0x66000000)
                        : const Color(0x220F2D2A),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: dockBg,
                      borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                      border: Border.all(color: dockBorder),
                    ),
                    child: Row(
                      children: List.generate(items.length, (idx) {
                        final item = items[idx];
                        final active = idx == selectedIndex;
                        final fg = active ? activeColor : inactiveColor;
                        return Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: Key('nav_tab_$idx'),
                              onTap: () => onSelected(idx),
                              borderRadius: BorderRadius.circular(11),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                height: double.infinity,
                                decoration: BoxDecoration(
                                  color:
                                      active ? activeFill : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    item.iconBuilder(active, fg),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        height: 1.1,
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
