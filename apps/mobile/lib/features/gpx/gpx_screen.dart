import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class GpxScreen extends ConsumerWidget {
  const GpxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.tabGpx)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.sprucePrimary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: AppTheme.sprucePrimary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          s.isRo
                              ? 'Înregistrare GPX & Strava (Etapa M4)'
                              : 'GPX Recording & Strava (Milestone M4)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _FeatureBullet(
                    icon: Icons.fiber_manual_record_rounded,
                    text: s.isRo
                        ? 'Înregistrare locală GPX pe pârtie (100% offline, fără consum inutil de rețea).'
                        : 'Local GPX recording on the slope (100% offline, zero cellular waste).',
                  ),
                  const SizedBox(height: 8),
                  _FeatureBullet(
                    icon: Icons.verified_outlined,
                    text: s.isRo
                        ? 'Validare automată urcări/coborâri: detectează pe ce instalații ai urcat și pe ce pârtii ai coborât, comparând cu punctele introduse manual.'
                        : 'Automatic lift/run validation: detects lifts and runs taken and cross-checks with manual points.',
                  ),
                  const SizedBox(height: 8),
                  _FeatureBullet(
                    icon: Icons.cloud_upload_outlined,
                    text: s.isRo
                        ? 'Upload direct al fișierului .gpx în Firebase Storage la finalul zilei + asociere automată cu elevii din grupă pentru export Strava.'
                        : 'Direct .gpx upload to Firebase Storage at day end + auto-linked to students for Strava upload.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureBullet({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.sprucePrimary),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
      ],
    );
  }
}
