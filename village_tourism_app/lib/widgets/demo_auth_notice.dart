import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../providers/tourist_session_provider.dart';

class DemoAuthNotice extends StatelessWidget {
  const DemoAuthNotice({
    this.showCode = false,
    this.isProfile = false,
    super.key,
  });

  final bool showCode;
  final bool isProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.forest,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isProfile
                  ? 'Demo profile · Saved for this app session.'
                  : showCode
                  ? 'Demo code: ${TouristSessionProvider.demoCode}. No email is sent.'
                  : 'Demo sign-in · No email is sent. Try the verification flow on the next screen.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.forest),
            ),
          ),
        ],
      ),
    );
  }
}
