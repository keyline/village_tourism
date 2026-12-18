import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/heritage_theme.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_update_provider.dart';
import '../app_branding.dart';
import '../providers/connection_provider.dart';
import '../screens/app_update/app_update_screen.dart';

class AppUpdateGuard extends StatefulWidget {
  const AppUpdateGuard({required this.child, this.openStore, super.key});

  final Widget child;
  final Future<bool> Function(Uri)? openStore;

  @override
  State<AppUpdateGuard> createState() => _AppUpdateGuardState();
}

class _AppUpdateGuardState extends State<AppUpdateGuard>
    with WidgetsBindingObserver {
  bool _blocked = false;
  bool _canHandlePop = false;
  late final Timer _timer;
  late final ConnectionProvider _connection;
  bool _wasOffline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connection = context.read<ConnectionProvider>();
    _wasOffline = _connection.isBlocked;
    _connection.addListener(_connectionChanged);
    _timer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          !_connection.isBlocked) {
        context.read<AppUpdateProvider>().check();
      }
    });
  }

  void _connectionChanged() {
    final recovered = _wasOffline && !_connection.isBlocked;
    _wasOffline = _connection.isBlocked;
    if (recovered) context.read<AppUpdateProvider>().check(force: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final update = context.read<AppUpdateProvider>();
      update.check(force: update.isBlocked);
    }
  }

  @override
  Future<bool> didPopRoute() async => _blocked;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _blocked;

  @override
  void dispose() {
    _timer.cancel();
    _connection.removeListener(_connectionChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final update = context.watch<AppUpdateProvider>();
    if (update.isBlocked != _blocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_blocked) FocusManager.instance.primaryFocus?.unfocus();
        NavigationNotification(canHandlePop: _blocked || _canHandlePop)
            .dispatch(context);
      });
    }
    _blocked = update.isBlocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<NavigationNotification>(
          onNotification: (notification) {
            _canHandlePop = notification.canHandlePop;
            if (_blocked) {
              const NavigationNotification(canHandlePop: true)
                  .dispatch(context);
              return true;
            }
            return false;
          },
          child: Offstage(
            offstage: _blocked,
            child: TickerMode(enabled: !_blocked, child: widget.child),
          ),
        ),
        if (!update.isReady)
          HeritageScaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!update.checkFailed)
                          Icon(
                            Icons.spa_outlined,
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        else
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 40,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          update.checkFailed
                              ? 'Unable to check app version'
                              : AppBranding.name,
                          textAlign: TextAlign.center,
                          style: update.checkFailed
                              ? null
                              : Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (!update.checkFailed) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Discover local experiences',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (update.checkFailed) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Please try again so we can verify that your '
                            'installed version is supported.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: update.isChecking
                                ? null
                                : () => update.check(force: true),
                            child: Text(
                              update.isChecking ? 'Checking...' : 'Try again',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else if (update.requiresUpdate)
          AppUpdateScreen(
            installedVersion: update.installedVersion!,
            minimumVersion: update.policy!.minimumVersion!.label,
            onUpdate: () {
              final uri = update.policy!.storeUrl!;
              return widget.openStore?.call(uri) ??
                  launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            onCheck: () => update.check(force: true),
            isChecking: update.isChecking,
            checkFailed: update.checkFailed,
          ),
      ],
    );
  }
}
