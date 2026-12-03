import 'package:flutter/foundation.dart';

import 'village.dart';

@immutable
class VillagerRegistration {
  const VillagerRegistration({
    required this.name,
    required this.address,
    required this.phone,
    required this.village,
  });

  final String name;
  final String address;
  final String phone;
  final Village village;
  String get formattedPhone => '+91 ${normalizePhone(phone)}';

  static String normalizePhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
  }

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter your full name.';
    return name.length > 80 ? 'Keep your name within 80 characters.' : null;
  }

  static String? validateAddress(String? value) {
    final address = value?.trim() ?? '';
    if (address.length < 10) {
      return 'Enter your address with at least 10 characters.';
    }
    return address.length > 300
        ? 'Keep your address within 300 characters.'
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
