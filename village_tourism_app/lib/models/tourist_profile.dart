import 'package:flutter/foundation.dart';

import '../service/phone_number.dart';

@immutable
class TouristProfile {
  const TouristProfile({
    required this.email,
    this.name = '',
    this.phone = '',
    this.address = '',
    this.id = 0,
    this.version = 1,
  });

  factory TouristProfile.fromJson(Map<String, dynamic> json) => TouristProfile(
    id: json['id'] as int,
    email: json['email'] as String,
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    address: json['address'] as String? ?? '',
    version: json['version'] as int,
  );

  final String email;
  final String name;
  final String phone;
  final String address;
  final int id;
  final int version;

  String get displayName => name.isEmpty ? 'Traveller' : name;

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address.';
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validateName(String? value) {
    return (value?.trim().length ?? 0) > 80
        ? 'Keep your name within 80 characters.'
        : null;
  }

  static String? validatePhone(String? value) => PhoneNumber.validate(value);
}
