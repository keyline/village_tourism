import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/villager_registration.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/villager_onboarding_provider.dart';

class VillagerPhoneForm extends StatefulWidget {
  const VillagerPhoneForm({super.key});
  @override
  State<VillagerPhoneForm> createState() => _VillagerPhoneFormState();
}

class _VillagerPhoneFormState extends State<VillagerPhoneForm> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(
    text: context.read<VillagerOnboardingProvider>().pendingPhone,
  );
  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_opening || !_formKey.currentState!.validate()) return;
    setState(() => _opening = true);
    final error = await context.read<VillagerOnboardingProvider>().requestCode(
      _phone.text,
    );
    if (!mounted) return;
    setState(() {
      _error = error;
      _opening = false;
    });
    if (error != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _opening = true);
    await context.pushNamed(AppRoutes.villagerVerifyPhone);
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('villager-login-phone'),
          controller: _phone,
          style: Theme.of(context).textTheme.bodyMedium,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          validator: VillagerRegistration.validatePhone,
          decoration: InputDecoration(
            labelText: 'Mobile number',
            hintText: '+91 98765 43210',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onFieldSubmitted: (_) => _continue(),
        ),
        const SizedBox(height: 10),
        Text(
          'Use the same number to return to your application. A new number starts a separate registration.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _opening ? null : _continue,
          child: const Text('Continue with mobile'),
        ),
      ],
    ),
  );
}
