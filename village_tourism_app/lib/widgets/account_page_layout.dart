import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigator/app_routes.dart';

import '../theme/heritage_theme.dart';

class AccountPageLayout extends StatelessWidget {
  const AccountPageLayout({
    required this.title,
    required this.heading,
    required this.description,
    required this.icon,
    required this.child,
    this.centerContent = false,
    this.onBack,
    super.key,
  });

  final String title;
  final String heading;
  final String description;
  final IconData icon;
  final Widget child;
  final bool centerContent;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              Theme.of(context).appBarTheme.titleTextStyle ??
              text.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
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
                    alignment: centerContent
                        ? Alignment.center
                        : Alignment.centerLeft,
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
                        icon,
                        size: 30,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    heading,
                    style: text.titleLarge,
                    textAlign: centerContent
                        ? TextAlign.center
                        : TextAlign.start,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: text.bodySmall,
                    textAlign: centerContent
                        ? TextAlign.center
                        : TextAlign.start,
                  ),
                  const SizedBox(height: 18),
                  if (centerContent)
                    DefaultTextStyle.merge(
                      textAlign: TextAlign.center,
                      child: child,
                    )
                  else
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
