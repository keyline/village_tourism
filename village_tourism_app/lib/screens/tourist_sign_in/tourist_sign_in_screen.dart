import 'package:flutter/material.dart';

import '../../widgets/account_page_layout.dart';
import 'widgets/email_sign_in_form.dart';

class TouristSignInScreen extends StatelessWidget {
  const TouristSignInScreen({this.returnTo, super.key});

  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    return AccountPageLayout(
      title: 'Tourist sign-in',
      centerContent: true,
      heading: 'A little closer to your next journey',
      description: 'Sign in with email to register for events and send enquiries. You can always browse as a guest.',
      icon: Icons.mail_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [EmailSignInForm(returnTo: returnTo)],
      ),
    );
  }
}
