import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../models/village.dart';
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
  late String _stateId =
      _draft?.village.state.id ?? context.read<LocationProvider>().state.id;
  late Village? _village = _draft?.village;
  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  void _continue() {
    if (_opening || !_formKey.currentState!.validate()) return;
    final error = context.read<VillagerOnboardingProvider>().submitRegistration(
      VillagerRegistration(
        name: _name.text,
        address: _address.text,
        phone: _phone.text,
        village: _village!,
      ),
    );
    setState(() => _error = error);
    if (error != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _opening = true);
    context.goNamed(AppRoutes.villagerApproval);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VillagerContactFields(name: _name, phone: _phone, address: _address),
          const SizedBox(height: 12),
          VillagerLocationFields(
            stateId: _stateId,
            village: _village,
            onStateChanged: (value) => setState(() {
              _stateId = value;
              _village = null;
            }),
            onVillageChanged: (value) => setState(() => _village = value),
          ),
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
            onPressed: _opening ? null : _continue,
            child: Text(
              _draft == null ? 'Submit for review' : 'Resubmit for review',
            ),
          ),
          const SizedBox(height: 6),
          const VillagerAccountSwitch(),
        ],
      ),
    ),
  );
}
