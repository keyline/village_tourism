import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/listing.dart';
import '../../../navigator/app_routes.dart';

class ListingActionBar extends StatelessWidget {
  const ListingActionBar({required this.listing, super.key});
  final Listing listing;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.pushNamed(
                AppRoutes.request,
                pathParameters: {AppRoutes.listingIdParameter: listing.id},
              ),
              icon: const Icon(Icons.mail_outline_rounded, size: 17),
              label: const Text('Send enquiry'),
            ),
          ),
        ),
      ),
    ),
  );
}
