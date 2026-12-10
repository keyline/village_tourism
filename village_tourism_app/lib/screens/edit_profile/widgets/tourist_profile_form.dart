import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_profile.dart';
import '../../../providers/tourist_session_provider.dart';

class TouristProfileForm extends StatefulWidget {
  const TouristProfileForm({
    required this.profile,
    required this.onSaved,
    super.key,
  });

  final TouristProfile profile;
  final VoidCallback onSaved;

  @override
  State<TouristProfileForm> createState() => _TouristProfileFormState();
}

class _TouristProfileFormState extends State<TouristProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.profile.name);
  late final _phoneController = TextEditingController(
    text: widget.profile.phone,
  );
  late final _addressController = TextEditingController(
    text: widget.profile.address,
  );
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<TouristSessionProvider>().updateProfile(
      name: _nameController.text,
      phone: _phoneController.text,
      address: _addressController.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<TouristSessionProvider>().isBusy;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('profile-name'),
              controller: _nameController,
              validator: TouristProfile.validateName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: const InputDecoration(
                labelText: 'Name (optional)',
                errorMaxLines: 3,
                hintText: 'How should we call you?',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('profile-email'),
              initialValue: widget.profile.email,
              readOnly: true,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: const InputDecoration(
                labelText: 'Email address',
                suffixIcon: Icon(Icons.lock_outline_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('profile-phone'),
              controller: _phoneController,
              validator: TouristProfile.validatePhone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: const InputDecoration(
                labelText: 'Phone number (optional)',
                errorMaxLines: 3,
                hintText: '+91 98765 43210',
              ),
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            Text(
              'Include your country code for an international number.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('profile-address'),
              controller: _addressController,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Address (optional)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: busy ? null : _save,
              child: const Text('Save profile'),
            ),
          ],
        ),
      ),
    );
  }
}
