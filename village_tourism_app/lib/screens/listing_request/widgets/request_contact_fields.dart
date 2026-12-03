import 'package:flutter/material.dart';

import '../../../models/tourist_activity.dart';
import '../../../models/tourist_profile.dart';

class RequestContactFields extends StatelessWidget {
  const RequestContactFields({
    required this.nameController,
    required this.phoneController,
    required this.email,
    super.key,
  });

  final TextEditingController nameController;
  final TextEditingController phoneController;
  final String email;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('request-name'),
          controller: nameController,
          style: style,
          validator: TouristActivity.validateName,
          autofillHints: const [AutofillHints.name],
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Your name',
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('request-email'),
          initialValue: email,
          readOnly: true,
          style: style,
          decoration: const InputDecoration(
            labelText: 'Verified email',
            suffixIcon: Icon(Icons.lock_outline_rounded, size: 17),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('request-phone'),
          controller: phoneController,
          style: style,
          validator: TouristProfile.validatePhone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Phone number (optional)',
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}
