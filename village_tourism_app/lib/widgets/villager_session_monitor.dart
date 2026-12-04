import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/villager_onboarding_provider.dart';

class VillagerSessionMonitor extends StatefulWidget {
  const VillagerSessionMonitor({required this.child, super.key});

  final Widget child;

  @override
  State<VillagerSessionMonitor> createState() => _VillagerSessionMonitorState();
}

class _VillagerSessionMonitorState extends State<VillagerSessionMonitor>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refresh(approvedOnly: true),
    );
  }

  void _refresh({bool approvedOnly = false}) {
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final provider = context.read<VillagerOnboardingProvider>();
    if (!provider.hasVerifiedPhone ||
        provider.isBusy ||
        (approvedOnly && !provider.isApproved)) {
      return;
    }
    unawaited(provider.refreshStatus());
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
  Widget build(BuildContext context) => widget.child;
}
