import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigator/app_routes.dart';
import '../theme/app_theme.dart';

class AccountPageLayout extends StatelessWidget {
  const AccountPageLayout({
    required this.title,
    required this.heading,
    required this.description,
    required this.icon,
    required this.child,
    this.onBack,
    super.key,
  });

  final String title;
  final String heading;
  final String description;
  final IconData icon;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(title, style: text.titleSmall),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed:
              onBack ??
              () => context.canPop()
                  ? context.pop()
                  : context.goNamed(AppRoutes.profile),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.sage,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 24, color: AppColors.forest),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(heading, style: text.titleLarge),
                  const SizedBox(height: 6),
                  Text(description, style: text.bodySmall),
                  const SizedBox(height: 18),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
