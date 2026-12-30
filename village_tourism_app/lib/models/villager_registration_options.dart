import 'package:flutter/foundation.dart';

@immutable
class VillagerTypeOption {
  const VillagerTypeOption({required this.value, required this.detailField});
  final String value;
  final String detailField;
}

@immutable
class VillagerRegistrationOptions {
  const VillagerRegistrationOptions({
    required this.types,
    required this.guideTypes,
  });

  factory VillagerRegistrationOptions.fromJson(Map<String, dynamic> json) {
    final types = (json['villager_types'] as List).map((row) {
      final value = row as Map<String, dynamic>;
      final field = value['detail_field'] as String;
      if (!['guide_type', 'other_type'].contains(field)) {
        throw const FormatException('Unsupported enterprise type.');
      }
      return VillagerTypeOption(
        value: value['value'] as String,
        detailField: field,
      );
    }).toList();
    if (types.map((type) => type.value).toSet().length != types.length) {
      throw const FormatException('Duplicate enterprise types.');
    }
    return VillagerRegistrationOptions(
      types: List.unmodifiable(types),
      guideTypes: List.unmodifiable(
        (json['guide_types'] as List).cast<String>(),
      ),
    );
  }

  final List<VillagerTypeOption> types;
  final List<String> guideTypes;
  VillagerTypeOption? typeFor(String value) =>
      types.where((type) => type.value == value).firstOrNull;

  String? validateDetails(String type, String guideType, String otherType) {
    final option = typeFor(type);
    if (option == null) return 'Select an available enterprise type.';
    if (option.detailField == 'guide_type' && !guideTypes.contains(guideType)) {
      return 'Select an available guide type.';
    }
    if (option.detailField == 'other_type') {
      if (otherType.trim().isEmpty) return 'Describe your enterprise type.';
      if (otherType.trim().length > 100) return 'Use up to 100 characters.';
    }
    return null;
  }
}
