import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/villager_onboarding_provider.dart';
import '../../../theme/heritage_theme.dart';

class VillagerStatusRefresh extends StatefulWidget {
  const VillagerStatusRefresh({super.key});

  @override
  State<VillagerStatusRefresh> createState() => _VillagerStatusRefreshState();
}

class _VillagerStatusRefreshState extends State<VillagerStatusRefresh>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  void _refresh() {
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final provider = context.read<VillagerOnboardingProvider>();
    if (!provider.isBusy && provider.hasVerifiedPhone) {
      unawaited(provider.refreshStatus());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerOnboardingProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          style: HeritageIdentity.of(context) == HeritageRegion.jharkhand
              ? Theme.of(context).filledButtonTheme.style
              : null,
          onPressed: provider.isBusy ? null : () => provider.refreshStatus(),
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: Text(
            provider.isBusy ? 'Checking?' : 'Check application status',
          ),
        ),
        if (provider.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              provider.error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
