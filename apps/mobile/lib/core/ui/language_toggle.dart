import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_lang.dart';
import '../providers/app_providers.dart';

/// Shared RO / EN segmented language switcher used across Login, Pending, and Settings.
class LanguageToggle extends ConsumerWidget {
  final bool compact;

  const LanguageToggle({super.key, this.compact = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLangProvider);
    return SegmentedButton<AppLang>(
      showSelectedIcon: false,
      style: compact
          ? const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
      segments: const [
        ButtonSegment(value: AppLang.ro, label: Text('RO')),
        ButtonSegment(value: AppLang.en, label: Text('EN')),
      ],
      selected: {lang},
      onSelectionChanged: (sel) =>
          ref.read(appLangProvider.notifier).setLang(sel.first),
    );
  }
}
