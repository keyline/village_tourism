import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/app_preferences_provider.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'widgets/settings_section.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppPreferencesProvider>();
    return WorkspacePage(
      title: 'Settings',
      fallbackRoute: AppRoutes.profile,
      child: WorkspaceBody(
        children: [
          SettingsSection(
            title: 'Reading & accessibility',
            children: [
              SwitchListTile.adaptive(
                title: const Text('Larger text'),
                subtitle: const Text(
                  'Use slightly larger text in SETU. Device font settings do not change the app.',
                ),
                value: settings.largerText,
                onChanged: settings.setLargerText,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                title: const Text('Reduce motion'),
                subtitle: const Text(
                  'Reduce screen transitions and animations.',
                ),
                value: settings.reduceMotion,
                onChanged: settings.setReduceMotion,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsSection(
            title: 'About & help',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline, size: 20),
                title: const Text('About SETU'),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => context.pushNamed(AppRoutes.about),
              ),
              const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Profiles, submitted listings and enquiries are saved to your account. Your enquiry contact details are shared with the listing host. No payments are collected in the app.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            settings.preferences == null
                ? 'Preferences apply for this session.'
                : 'Preferences are saved on this device.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (settings.saveError != null) ...[
            const SizedBox(height: 8),
            Text(
              settings.saveError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: settings.retrySave,
              child: const Text('Retry saving'),
            ),
          ],
        ],
      ),
    );
  }
}
