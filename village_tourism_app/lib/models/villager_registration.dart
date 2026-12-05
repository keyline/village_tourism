import 'package:flutter/foundation.dart';

import 'village.dart';

@immutable
class VillagerRegistration {
  const VillagerRegistration({
    required this.firstName,
    this.lastName = '',
    this.address = '',
    required this.phone,
    required this.village,
    this.additionalVillages = const [],
    this.villagerType = '',
    this.guideType = '',
    this.otherType = '',
  });

  final String firstName;
  final String lastName;
  String get name => '$firstName $lastName'.trim();
  final String address;
  final String phone;
  final Village village;
  final List<Village> additionalVillages;
  List<Village> get villages =>
      List.unmodifiable([village, ...additionalVillages]);
  final String villagerType;
  final String guideType;
  final String otherType;
  String get formattedPhone => '+91 ${normalizePhone(phone)}';

  static String normalizePhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
  }

  static String? validateFirstName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter your first name.';
    return name.length > 40
        ? 'Keep your first name within 40 characters.'
        : null;
  }

  static String? validateLastName(String? value) {
    return (value?.trim().length ?? 0) > 40
        ? 'Keep your last name within 40 characters.'
        : null;
  }

  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(phone) ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(normalizePhone(phone))) {
      return 'Enter a valid 10-digit Indian mobile number.';
    }
    return null;
  }
}
