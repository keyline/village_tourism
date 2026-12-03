import 'package:flutter/material.dart';

import '../../../models/villager_registration.dart';

class VillagerContactFields extends StatelessWidget {
  const VillagerContactFields({
    required this.name,
    required this.phone,
    required this.address,
    super.key,
  });
  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController address;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('villager-name'),
          controller: name,
          style: style,
          validator: VillagerRegistration.validateName,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Full name',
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
                'Use “Switch villager account” to register another number.',
            suffixIcon: Icon(Icons.verified_outlined, size: 17),
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('villager-address'),
          controller: address,
          style: style,
          validator: VillagerRegistration.validateAddress,
          keyboardType: TextInputType.multiline,
          minLines: 2,
          maxLines: 4,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          autofillHints: const [AutofillHints.fullStreetAddress],
          decoration: const InputDecoration(
            labelText: 'Address',
            hintText: 'House or locality, nearby landmark and postal code',
            alignLabelWithHint: true,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}
