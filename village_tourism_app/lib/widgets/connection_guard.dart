import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/connection_provider.dart';
import '../screens/no_internet/no_internet_screen.dart';

class ConnectionGuard extends StatefulWidget {
  const ConnectionGuard({required this.child, super.key});

  final Widget child;

  @override
  State<ConnectionGuard> createState() => _ConnectionGuardState();
}

class _ConnectionGuardState extends State<ConnectionGuard>
    with WidgetsBindingObserver {
  bool _blocked = false;
  bool _canHandlePop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    context.read<ConnectionProvider>().setAppActive(
      state == null || state == AppLifecycleState.resumed,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final connection = context.read<ConnectionProvider>();
    connection.setAppActive(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed) {
      connection.check();
    }
  }

  @override
  Future<bool> didPopRoute() async => _blocked;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _blocked;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = context.watch<ConnectionProvider>();
    if (connection.isBlocked != _blocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_blocked) FocusManager.instance.primaryFocus?.unfocus();
        // Android must send Back to Flutter even when the underlying route is a root page.
        NavigationNotification(canHandlePop: _blocked || _canHandlePop)
            .dispatch(context);
      });
    }
    _blocked = connection.isBlocked;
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
        if (_blocked)
          NoInternetScreen(
            issue: connection.issue!,
            onRetry: connection.retry,
            isChecking: connection.isChecking,
            retryFailed: connection.retryFailed,
          ),
      ],
    );
  }
}
