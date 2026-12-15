import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/villager_verification_notice.dart';
import 'widgets/villager_otp_form.dart';

class VillagerPhoneOtpScreen extends StatefulWidget {
  const VillagerPhoneOtpScreen({super.key});
  @override
  State<VillagerPhoneOtpScreen> createState() => _VillagerPhoneOtpScreenState();
}

class _VillagerPhoneOtpScreenState extends State<VillagerPhoneOtpScreen> {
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

  void _changeDetails() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.villagerSignIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerOnboardingProvider>();
    return AccountPageLayout(
      title: 'Phone verification',
      centerContent: true,
      heading: 'Verify your mobile number',
      description:
          'Enter the 6-digit code for ${provider.formattedPhone}. Verify to open your account or continue registration.',
      icon: Icons.sms_outlined,
      onBack: _changeDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _changeDetails,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: const Text('Change mobile number'),
            ),
          ),
          const VillagerVerificationNotice(),
          const SizedBox(height: 16),
          VillagerOtpForm(
            expired: provider.codeExpired,
            resendSeconds: provider.resendSeconds,
          ),
        ],
      ),
    );
  }
}
