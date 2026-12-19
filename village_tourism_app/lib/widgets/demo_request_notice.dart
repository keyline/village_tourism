import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DemoRequestNotice extends StatelessWidget {
  const DemoRequestNotice({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.forTheme(context, JharkhandColors.highlight),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      'Demo mode · Requests stay in this app session. Nothing is sent to a host.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}
