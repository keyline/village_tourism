import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/villager_onboarding_provider.dart';
import '../../../widgets/app_dropdown_field.dart';

class VillagerTypeFields extends StatelessWidget {
  const VillagerTypeFields({
    required this.type,
    required this.guideType,
    required this.otherType,
    required this.onTypeChanged,
    required this.onGuideChanged,
    super.key,
  });
  final String? type;
  final String? guideType;
  final TextEditingController otherType;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onGuideChanged;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<VillagerOnboardingProvider>();
    final options = session.registrationOptions;
    if (session.loadingRegistrationOptions) {
      return const LinearProgressIndicator(
        minHeight: 2,
        semanticsLabel: 'Loading registration options',
      );
    }
    if (options == null || options.types.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(
              session.registrationOptionsError ??
                  'No enterprise types are available. Please try again later.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Flexible(
            child: TextButton(
              onPressed: session.loadRegistrationOptions,
              child: const Text('Retry options', textAlign: TextAlign.center),
            ),
          ),
        ],
      );
    }
    final selectedType = options.typeFor(type ?? '');
    final selectedGuide = options.guideTypes.contains(guideType)
        ? guideType
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeyedSubtree(
          key: const Key('villager-type'),
          child: AppDropdownField<String>(
            key: ValueKey(selectedType?.value),
            label: 'Enterprise type',
            initialValue: selectedType?.value,
            options: {
              for (final option in options.types) option.value: option.value,
            },
            validator: (value) =>
                value == null ? 'Select your enterprise type.' : null,
            onChanged: (value) {
              if (value != null) onTypeChanged(value);
            },
          ),
        ),
        if (selectedType?.detailField == 'guide_type') ...[
          const SizedBox(height: 12),
          AppDropdownField<String>(
            key: ValueKey('villager-guide-type-$selectedGuide'),
            label: 'Guide type',
            menuMaxLines: 3,
            initialValue: selectedGuide,
            options: {for (final guide in options.guideTypes) guide: guide},
            validator: (value) =>
                value == null ? 'Select your guide type.' : null,
            onChanged: (value) {
              if (value != null) onGuideChanged(value);
            },
          ),
        ],
        if (selectedType?.detailField == 'other_type') ...[
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('villager-other-type'),
            controller: otherType,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Describe your type',
              hintText: 'e.g. Local artisan or homestay host',
              errorMaxLines: 3,
            ),
            validator: (value) =>
                options.validateDetails(type ?? '', '', value ?? ''),
          ),
        ],
      ],
    );
  }
}
