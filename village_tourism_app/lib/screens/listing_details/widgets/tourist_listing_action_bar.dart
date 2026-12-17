import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/tourist_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../villager_content/content_preview_media.dart';

class TouristListingActionBar extends StatelessWidget {
  const TouristListingActionBar({required this.listing, super.key});

  final TouristListing listing;

  Future<void> _call(BuildContext context, List<String> numbers) async {
    final number = numbers.length == 1
        ? numbers.single
        : await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            useSafeArea: true,
            isScrollControlled: true,
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.sizeOf(context).height * .75,
            ),
            builder: (sheetContext) => SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Choose a number to call',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final number in numbers)
                          ListTile(
                            leading: const Icon(Icons.phone_outlined),
                            title: Text(number),
                            onTap: () => Navigator.pop(sheetContext, number),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
    if (number != null && context.mounted) {
      await openContentLink(context, Uri(scheme: 'tel', path: number));
    }
  }

  @override
  Widget build(BuildContext context) {
    final numbers = listing.contactNumbers
        .map((number) => number.trim())
        .where((number) => number.isNotEmpty)
        .toSet()
        .toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('enquire-button'),
                      onPressed: listing.canEnquire
                          ? () => context.pushNamed(
                              AppRoutes.enquire,
                              pathParameters: {
                                'module': listing.module,
                                'contentId': '${listing.id}',
                              },
                            )
                          : null,
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: const Text('Enquire'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Tooltip(
                      message: numbers.isEmpty
                          ? 'No phone number available'
                          : 'Call the listing contact',
                      child: OutlinedButton.icon(
                        key: const Key('call-button'),
                        onPressed: numbers.isEmpty
                            ? null
                            : () => _call(context, numbers),
                        icon: const Icon(Icons.phone_outlined, size: 18),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
