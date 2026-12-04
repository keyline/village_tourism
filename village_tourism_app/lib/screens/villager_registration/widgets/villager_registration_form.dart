import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../providers/village_directory_provider.dart';
import '../../../models/villager_registration.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/villager_onboarding_provider.dart';
import '../../../widgets/villager_account_switch.dart';
import 'villager_contact_fields.dart';
import 'villager_location_fields.dart';

class VillagerRegistrationForm extends StatefulWidget {
  const VillagerRegistrationForm({super.key});
  @override
  State<VillagerRegistrationForm> createState() =>
      _VillagerRegistrationFormState();
}

class _VillagerRegistrationFormState extends State<VillagerRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  late final _draft = context.read<VillagerOnboardingProvider>().draft;
  late final _name = TextEditingController(text: _draft?.name);
  late final _phone = TextEditingController(
    text: context.read<VillagerOnboardingProvider>().formattedPhone,
  );
  late final _address = TextEditingController(text: _draft?.address);
  late final _directory = context.read<VillageDirectoryProvider>();

  @override
  void initState() {
    super.initState();
    final stateId =
        _draft?.village.state.id ?? context.read<LocationProvider>().state.id;
    Future.microtask(() {
      if (mounted) {
        _directory.load(stateId: stateId, villageId: _draft?.village.id);
      }
    });
  }

  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_opening ||
        !_directory.canSelectVillage ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _opening = true);
    final error = await context
        .read<VillagerOnboardingProvider>()
        .submitRegistration(
          VillagerRegistration(
            name: _name.text,
            address: _address.text,
            phone: _phone.text,
            village: _directory.village!,
          ),
        );
    if (!mounted) return;
    setState(() {
      _error = error;
      _opening = false;
    });
    if (error != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _opening = true);
    context.goNamed(AppRoutes.villagerApproval);
  }

  @override
  Widget build(BuildContext context) {
    final directory = context.watch<VillageDirectoryProvider>();
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VillagerContactFields(
              name: _name,
              phone: _phone,
              address: _address,
            ),
            const SizedBox(height: 12),
            const VillagerLocationFields(),
            const SizedBox(height: 12),
            Text(
              'Your phone is used for verification and is not shown publicly. Your profile and each listing need separate manual approval.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('villager-continue'),
              onPressed: _opening || !directory.canSelectVillage
                  ? null
                  : _continue,
              child: Text(
                _opening
                    ? 'Submitting?'
                    : _draft == null
                    ? 'Submit for review'
                    : 'Resubmit for review',
              ),
            ),
            const SizedBox(height: 6),
            const VillagerAccountSwitch(),
          ],
        ),
      ),
    );
  }
}
