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
import 'villager_type_fields.dart';

class VillagerRegistrationForm extends StatefulWidget {
  const VillagerRegistrationForm({super.key});
  @override
  State<VillagerRegistrationForm> createState() =>
      _VillagerRegistrationFormState();
}

class _VillagerRegistrationFormState extends State<VillagerRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  late final _draft = context.read<VillagerOnboardingProvider>().draft;
  late final _firstName = TextEditingController(text: _draft?.firstName);
  late final _lastName = TextEditingController(text: _draft?.lastName);
  late final _phone = TextEditingController(
    text: context.read<VillagerOnboardingProvider>().formattedPhone,
  );
  late final _otherType = TextEditingController(text: _draft?.otherType);
  late String? _type = _draft?.villagerType.isNotEmpty == true
      ? _draft!.villagerType
      : null;
  late String? _guideType = _draft?.guideType.isNotEmpty == true
      ? _draft!.guideType
      : null;
  late final _directory = context.read<VillageDirectoryProvider>();

  @override
  void initState() {
    super.initState();
    final stateId =
        _draft?.village.state.id ?? context.read<LocationProvider>().state.id;
    Future.microtask(() {
      if (mounted) {
        _directory.load(
          stateId: stateId,
          villageId: _draft?.village.id,
          selectedVillages: _draft?.villages ?? const [],
        );
        context.read<VillagerOnboardingProvider>().loadRegistrationOptions();
      }
    });
  }

  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _otherType.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_opening ||
        _directory.isLoading ||
        _directory.error != null ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _opening = true);
    final error = await context
        .read<VillagerOnboardingProvider>()
        .submitRegistration(
          VillagerRegistration(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            phone: _phone.text,
            village: _directory.selectedVillages.first,
            additionalVillages: _directory.selectedVillages.skip(1).toList(),
            villagerType: _type!,
            guideType: _guideType ?? '',
            otherType: _otherType.text,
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
    final session = context.watch<VillagerOnboardingProvider>();
    return AbsorbPointer(
      absorbing: _opening || session.isBusy,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VillagerContactFields(
                firstName: _firstName,
                lastName: _lastName,
                phone: _phone,
              ),
              const SizedBox(height: 12),
              VillagerTypeFields(
                type: _type,
                guideType: _guideType,
                otherType: _otherType,
                onTypeChanged: (value) => setState(() {
                  _type = value;
                  _guideType = null;
                  _otherType.clear();
                  _error = null;
                }),
                onGuideChanged: (value) => setState(() => _guideType = value),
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
                onPressed:
                    _opening ||
                        session.isBusy ||
                        directory.isLoading ||
                        directory.error != null ||
                        directory.states.isEmpty ||
                        session.loadingRegistrationOptions ||
                        session.registrationOptions == null ||
                        session.registrationOptions!.types.isEmpty
                    ? null
                    : _continue,
                child: Text(
                  _opening
                      ? 'Submitting...'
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
      ),
    );
  }
}
