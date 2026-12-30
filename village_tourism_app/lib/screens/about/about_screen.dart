import 'package:flutter/material.dart';

import '../../app_branding.dart';
import '../../navigator/app_routes.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import '../settings/widgets/settings_section.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => WorkspacePage(
    title: 'About SETU',
    fallbackRoute: AppRoutes.settings,
    child: WorkspaceBody(
      children: [
        Text(AppBranding.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          AppBranding.subtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(AppBranding.tagline, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        const SettingsSection(
          title: 'Using SETU',
          children: [
            Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Explore local communities'),
                  SizedBox(height: 4),
                  Text(
                    'Discover village experiences, events, crafts and accommodation across Odisha and Jharkhand.',
                  ),
                  SizedBox(height: 14),
                  Text('Accounts & privacy'),
                  SizedBox(height: 4),
                  Text(
                    'Tourists sign in by email. Enterprises use a mobile number and need manual approval. Share your phone only when you want a host to contact you.',
                  ),
                  SizedBox(height: 14),
                  Text('Enquiries & payments'),
                  SizedBox(height: 4),
                  Text(
                    'Read host replies in My Activity. Availability, final prices and any payments are arranged directly with the host.',
                  ),
                  SizedBox(height: 14),
                  Text('Preview information'),
                  SizedBox(height: 4),
                  Text(
                    'Photos, prices and schedules in this preview are illustrative. Confirm details with the host before making travel plans.',
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: AppBranding.name,
          ),
          child: const Text('Open-source licences'),
        ),
      ],
    ),
  );
}
