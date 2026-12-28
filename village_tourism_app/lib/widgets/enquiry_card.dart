import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/enquiry.dart';
import '../models/tourist_listing.dart';
import '../navigator/app_routes.dart';
import '../theme/app_theme.dart';

class EnquiryCard extends StatelessWidget {
  const EnquiryCard({required this.enquiry, this.host = false, super.key});
  final Enquiry enquiry;
  final bool host;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: InkWell(
        key: ValueKey('enquiry-${enquiry.id}'),
        onTap: () => context.pushNamed(
          host ? AppRoutes.villagerEnquiryDetails : AppRoutes.enquiryDetails,
          pathParameters: {'enquiryId': '${enquiry.id}'},
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                touristListingModules[enquiry.module]!,
                style: text.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(enquiry.displayListingName, style: text.titleSmall),
              if (enquiry.listingAvailable == false) ...[
                const SizedBox(height: 5),
                Text('Listing unavailable', style: text.bodySmall),
              ],
              if (host) ...[
                const SizedBox(height: 5),
                Text(enquiry.name, style: text.bodySmall),
              ],
              const SizedBox(height: 8),
              Text(
                enquiry.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(enquiry.statusLabel, style: text.labelSmall),
                  ),
                  Text(
                    DateFormat('d MMM yyyy').format(enquiry.createdAt),
                    style: text.labelSmall?.copyWith(
                      color: AppColors.forTheme(context, AppColors.muted),
                    ),
                  ),
                  Text(
                    enquiry.reference,
                    style: text.labelSmall?.copyWith(
                      color: AppColors.forTheme(context, AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
