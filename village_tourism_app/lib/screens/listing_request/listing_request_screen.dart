import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/listing.dart';
import '../../navigator/app_routes.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/demo_request_notice.dart';
import '../../widgets/request_listing_summary.dart';

import 'widgets/listing_request_form.dart';

class ListingRequestScreen extends StatelessWidget {
  const ListingRequestScreen({required this.listing, super.key});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    return AccountPageLayout(
      title: 'Send an enquiry',
      heading: 'Connect with the host',
      description: 'Ask about an event, product, service or stay. This is an enquiry, not a confirmed booking.',
      icon: Icons.mail_outline_rounded,
      onBack: () => context.canPop()
          ? context.pop()
          : context.goNamed(
              AppRoutes.listingDetails,
              pathParameters: {AppRoutes.listingIdParameter: listing.id},
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RequestListingSummary(listing: listing),
          const SizedBox(height: 12),
          const DemoRequestNotice(),
          const SizedBox(height: 16),
          ListingRequestForm(key: ValueKey(listing.id), listing: listing),
        ],
      ),
    );
  }
}
