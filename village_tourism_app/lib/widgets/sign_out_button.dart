import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/app_session_provider.dart';

class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () {
      FocusManager.instance.primaryFocus?.unfocus();
      context.read<AppSessionProvider>().signOut();
      context.goNamed(AppRoutes.profile);
    },
    icon: const Icon(Icons.logout_rounded, size: 17),
    label: const Text('Sign out'),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  );
}
