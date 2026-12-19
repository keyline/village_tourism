import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ExplorePrompt extends StatelessWidget {
  const ExplorePrompt({
    super.key,
    required this.title,
    required this.icon,
    required this.heading,
    required this.description,
    required this.onExplore,
    this.actionLabel = 'Explore villages',
    this.actionIcon = Icons.explore_outlined,
  });

  final String title;
  final IconData icon;
  final String heading;
  final String description;
  final VoidCallback onExplore;
  final String actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(22),
              sliver: SliverToBoxAdapter(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 64),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: AppColors.forTheme(
                          context,
                          JharkhandColors.primary,
                        ),
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      heading,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.forTheme(context, AppColors.muted),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: onExplore,
                      icon: Icon(actionIcon, size: 17),
                      label: Text(actionLabel),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
