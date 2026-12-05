import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/villager_listing_repository.dart';
import '../providers/villager_onboarding_provider.dart';
import '../theme/app_theme.dart';

class PrivateListingPhoto extends StatefulWidget {
  const PrivateListingPhoto({
    required this.reference,
    required this.fit,
    super.key,
  });

  final String reference;
  final BoxFit fit;

  @override
  State<PrivateListingPhoto> createState() => _PrivateListingPhotoState();
}

class _PrivateListingPhotoState extends State<PrivateListingPhoto> {
  String? _identity;
  String? _reference;
  Future<Uint8List>? _photo;

  @override
  Widget build(BuildContext context) {
    final token = context.select<VillagerOnboardingProvider, String?>(
      (session) => session.isApproved ? session.accessToken : null,
    );
    if (token != _identity || widget.reference != _reference) {
      _identity = token;
      _reference = widget.reference;
      _photo = token == null
          ? null
          : context.read<VillagerListingRepository>().fetchPhoto(
              token,
              widget.reference,
            );
    }
    return FutureBuilder<Uint8List>(
      key: ValueKey('$token:${widget.reference}'),
      future: _photo,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: widget.fit,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
          );
        }
        return const _PhotoPlaceholder();
      },
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.sage,
    child: Center(
      child: Icon(Icons.landscape_outlined, color: AppColors.forest, size: 32),
    ),
  );
}
