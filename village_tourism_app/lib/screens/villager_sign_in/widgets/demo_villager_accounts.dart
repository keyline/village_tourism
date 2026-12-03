import 'package:flutter/material.dart';

import '../../../data/demo_villager_accounts.dart';

class DemoVillagerAccounts extends StatelessWidget {
  const DemoVillagerAccounts({required this.onSelected, super.key});
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('Try a demo account', style: text.labelLarge),
      children: [
        for (final application in demoVillagerApplications)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(application.status.label, style: text.labelLarge),
            subtitle: Text(
              application.registration.formattedPhone,
              style: text.bodySmall,
            ),
            trailing: const Icon(Icons.arrow_upward_rounded, size: 17),
            onTap: () => onSelected(application.registration.phone),
          ),
      ],
    );
  }
}
