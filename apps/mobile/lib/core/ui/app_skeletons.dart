import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../theme/app_theme.dart';

/// Dedicated shimmer loading skeletons for the app's primary data screens,
/// built on `flutter_core_ui`'s [AppShimmer] and [Skeleton].
class CampsListSkeleton extends StatelessWidget {
  const CampsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveContentContainer(
      maxWidth: ScreenBreakpoints.feedMaxWidth,
      child: AppShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            14,
            12,
            14,
            AppTheme.dockClearance(context, extra: 24),
          ),
          children: [
            const Skeleton(height: 12, width: 90),
            const SizedBox(height: 6),
            const Skeleton(height: 24, width: 170),
            const SizedBox(height: 16),
            for (var i = 0; i < 3; i++) ...[
              Container(
                decoration: AppTheme.cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(
                      height: 132,
                      width: double.infinity,
                      radius: BorderRadius.zero,
                    ),
                    Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Skeleton(height: 14, width: 150),
                          Spacer(),
                          Skeleton(height: 22, width: 58),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class GroupScreenSkeleton extends StatelessWidget {
  const GroupScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveContentContainer(
      maxWidth: ScreenBreakpoints.feedMaxWidth,
      child: AppShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            14,
            12,
            14,
            AppTheme.dockClearance(context, extra: 24),
          ),
          children: [
            const Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(height: 12, width: 110),
                    SizedBox(height: 6),
                    Skeleton(height: 22, width: 190),
                  ],
                ),
                Spacer(),
                Skeleton(height: 36, width: 88),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: AppTheme.cardDecoration(context),
              child: const Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Skeleton(height: 36)),
                      SizedBox(width: 8),
                      Expanded(child: Skeleton(height: 36)),
                      SizedBox(width: 8),
                      Expanded(child: Skeleton(height: 36)),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Skeleton(height: 14, width: 130),
                      Spacer(),
                      Skeleton(height: 20, width: 64),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < 4; i++) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: AppTheme.cardDecoration(context),
                child: const Row(
                  children: [
                    Skeleton(
                      height: 36,
                      width: 36,
                      radius: BorderRadius.all(Radius.circular(10)),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Skeleton(height: 14, width: 140),
                          SizedBox(height: 6),
                          Skeleton(height: 11, width: 95),
                        ],
                      ),
                    ),
                    Skeleton(height: 28, width: 54),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class CampDetailSkeleton extends StatelessWidget {
  const CampDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveContentContainer(
      maxWidth: ScreenBreakpoints.feedMaxWidth,
      child: AppShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const Skeleton(
              height: 190,
              width: double.infinity,
              radius: BorderRadius.zero,
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Expanded(child: Skeleton(height: 76)),
                      SizedBox(width: 10),
                      Expanded(child: Skeleton(height: 76)),
                      SizedBox(width: 10),
                      Expanded(child: Skeleton(height: 76)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: AppTheme.cardDecoration(context),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(height: 15, width: 140),
                        SizedBox(height: 10),
                        Skeleton(height: 13, width: double.infinity),
                        SizedBox(height: 8),
                        Skeleton(height: 13, width: 220),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Skeleton(height: 110, width: double.infinity),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class UsersListSkeleton extends StatelessWidget {
  const UsersListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 32),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(context),
          child: const Row(
            children: [
              Skeleton(
                height: 40,
                width: 40,
                radius: BorderRadius.all(Radius.circular(20)),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(height: 14, width: 150),
                    SizedBox(height: 6),
                    Skeleton(height: 11, width: 190),
                  ],
                ),
              ),
              Skeleton(height: 26, width: 64),
            ],
          ),
        ),
      ),
    );
  }
}
