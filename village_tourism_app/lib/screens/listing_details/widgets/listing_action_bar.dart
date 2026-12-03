import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_activity_provider.dart';

class ListingActionBar extends StatelessWidget {
  const ListingActionBar({required this.listing, super.key});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final activities = context.watch<TouristActivityProvider>();
    final isEvent = listing.type == ListingType.event;
    final registration = activities.registrationFor(listing);
    final closed =
        isEvent &&
        !activities.registrationOpen(listing) &&
        registration == null;
    return SafeArea(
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
                onPressed: closed
                    ? null
                    : () {
                        if (registration != null) {
                          context.pushNamed(
                            AppRoutes.activityDetails,
                            pathParameters: {
                              AppRoutes.activityIdParameter: registration.id,
                            },
                          );
                        } else {
                          context.pushNamed(
                            AppRoutes.request,
                            pathParameters: {
                              AppRoutes.listingIdParameter: listing.id,
                            },
                          );
                        }
                      },
                icon: Icon(
                  isEvent
                      ? Icons.event_available_outlined
                      : Icons.mail_outline_rounded,
                  size: 17,
                ),
                label: Text(
                  registration != null
                      ? 'View registration'
                      : closed
                      ? 'Registration closed'
                      : isEvent
                      ? 'Register for event'
                      : 'Send enquiry',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
