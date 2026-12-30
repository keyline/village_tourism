import 'package:flutter/material.dart';

import '../../../models/villager_registration.dart';

class VillagerContactFields extends StatelessWidget {
  const VillagerContactFields({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    super.key,
  });
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController phone;
  final TextEditingController email;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('villager-first-name'),
          controller: firstName,
          style: style,
          validator: VillagerRegistration.validateFirstName,
          maxLength: 40,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.givenName],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'First name',
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('villager-last-name'),
          controller: lastName,
          style: style,
          validator: VillagerRegistration.validateLastName,
          maxLength: 40,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.familyName],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Last name (optional)',
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('villager-phone'),
          controller: phone,
          readOnly: true,
          style: style,
          validator: VillagerRegistration.validatePhone,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Verified mobile number',
            hintText: '+91 98765 43210',
            errorMaxLines: 3,
            helperText:
                'Use “Switch enterprise account” to register another number.',
            suffixIcon: Icon(Icons.verified_outlined, size: 17),
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('villager-email'),
          controller: email,
          style: style,
          validator: VillagerRegistration.validateEmail,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Email (optional)',
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}
