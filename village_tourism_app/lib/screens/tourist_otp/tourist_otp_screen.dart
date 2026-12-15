import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../navigator/tourist_destination.dart';
import '../../providers/tourist_session_provider.dart';
import '../../widgets/account_page_layout.dart';
import 'widgets/otp_code_form.dart';

class TouristOtpScreen extends StatefulWidget {
  const TouristOtpScreen({this.returnTo, super.key});

  final String? returnTo;

  @override
  State<TouristOtpScreen> createState() => _TouristOtpScreenState();
}

class _TouristOtpScreenState extends State<TouristOtpScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _changeEmail() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(
        AppRoutes.signIn,
        queryParameters: touristReturnQuery(widget.returnTo),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<TouristSessionProvider>();
    return AccountPageLayout(
      title: 'Email verification',
      centerContent: true,
      heading: 'Verify your email',
      description:
          'Enter the 6-digit code for ${session.pendingEmail ?? 'your email address'}.',
      icon: Icons.mark_email_read_outlined,
      onBack: _changeEmail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _changeEmail,
              child: const Text('Change email'),
            ),
          ),
          if (session.localCode != null) ...[
            Text(
              'Local test code: ${session.localCode}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
          ],
          OtpCodeForm(
            returnTo: widget.returnTo,
            resendSeconds: session.resendSeconds,
            expired: session.codeExpired,
          ),
        ],
      ),
    );
  }
}
