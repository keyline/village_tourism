import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/tourist_session_provider.dart';
import '../../widgets/profile_app_options.dart';
import 'widgets/guest_profile.dart';
import '../../widgets/sign_out_button.dart';
import 'widgets/signed_in_profile.dart';
import 'widgets/villager_entry_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: RefreshIndicator(
          onRefresh: context.read<TouristSessionProvider>().refreshProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Profile',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: profile == null
                      ? TextAlign.center
                      : TextAlign.start,
                ),
                const SizedBox(height: 20),
                if (profile == null)
                  const GuestProfile()
                else
                  SignedInProfile(profile: profile),
                if (profile == null) ...[
                  const Divider(height: 28),
                  const VillagerEntryCard(),
                ],
                if (profile != null) const SignOutButton(),
                const ProfileAppOptions(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
