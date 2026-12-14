import 'package:flutter/foundation.dart';

import '../service/phone_number.dart';

import 'village.dart';
import 'tourism_state.dart';
import 'tourism_district.dart';

@immutable
class VillagerRegistration {
  const VillagerRegistration({
    required this.firstName,
    this.lastName = '',
    this.address = '',
    required this.phone,
    this.village,
    this.email = '',
    this._state,
    this._district,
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
  final Village? village;
  final String email;
  final TourismState? _state;
  final TourismDistrict? _district;
  TourismState? get state => _state ?? village?.state;
  TourismDistrict? get district =>
      _district ??
      (village?.district.isNotEmpty == true
          ? TourismDistrict(id: village!.districtKey, name: village!.district)
          : null);
  int? get stateId => state?.databaseId ?? village?.stateId;
  int? get districtId =>
      int.tryParse(district?.id ?? '') ?? village?.districtId;
  String get locationLabel {
    final parts = [
      village?.name ?? district?.name,
      state?.label,
    ].whereType<String>().where((value) => value.isNotEmpty).toList();
    return parts.isEmpty ? 'Location not added' : parts.join(', ');
  }

  final List<Village> additionalVillages;
  List<Village> get villages =>
      List.unmodifiable([?village, ...additionalVillages]);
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

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return null;
    return email.length <= 255 &&
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? null
        : 'Enter a valid email address.';
  }

  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (PhoneNumber.validate(phone) != null ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(normalizePhone(phone))) {
      return 'Enter a valid 10-digit Indian mobile number.';
    }
    return null;
  }
}
