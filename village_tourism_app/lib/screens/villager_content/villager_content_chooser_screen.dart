import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigator/app_routes.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'content_module_cards.dart';

class VillagerContentChooserScreen extends StatelessWidget {
  const VillagerContentChooserScreen({super.key});
  @override
  Widget build(BuildContext context) => WorkspacePage(
    title: 'Create listing',
    child: WorkspaceBody(
      children: [
        Text(
          'What would you like to share?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Choose a section to open its registration form.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        ContentModuleCards(
          onSelected: (module) => context.pushNamed(
            AppRoutes.villagerCreateContent,
            pathParameters: {'module': module.id},
          ),
        ),
      ],
    ),
  );
}
