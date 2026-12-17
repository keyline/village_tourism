import 'package:flutter/material.dart';

import '../theme/heritage_theme.dart';

import 'package:provider/provider.dart';

import '../providers/villager_onboarding_provider.dart';

class VillagerSessionRestore extends StatelessWidget {
  const VillagerSessionRestore({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<VillagerOnboardingProvider>();
    if (!session.isRestoring && session.restoreError == null) return child;
    return HeritageScaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (session.isRestoring) ...[
                  const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(height: 12),
                  const Text('Restoring your login...'),
                ] else ...[
                  Text(session.restoreError!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: session.restoreSession,
                    child: const Text('Try again'),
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
