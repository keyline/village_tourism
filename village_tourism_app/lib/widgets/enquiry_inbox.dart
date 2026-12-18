import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/enquiry_provider.dart';
import 'enquiry_card.dart';

class EnquiryInbox extends StatelessWidget {
  const EnquiryInbox({this.host = false, super.key});
  final bool host;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EnquiryProvider>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${provider.total} ${provider.total == 1 ? 'enquiry' : 'enquiries'}',
                style: text.titleSmall,
              ),
            ),
            IconButton(
              tooltip: 'Refresh enquiries',
              onPressed: provider.isLoading
                  ? null
                  : () => provider.load(refresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 21),
            ),
          ],
        ),
        if (provider.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.error!,
                  style: text.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                TextButton(
                  onPressed: () => provider.load(refresh: true),
                  child: const Text('Retry enquiries'),
                ),
              ],
            ),
          ),
        if (provider.isLoading && provider.items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (provider.hasLoaded && provider.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  child: Icon(
                    Icons.mail_outline_rounded,
                    size: 32,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text('No enquiries yet', style: text.titleMedium),
                const SizedBox(height: 6),
                Text(
                  host ? 'Enquiries from travellers will appear here.' : 'Ask a host about a listing to start your first enquiry.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        for (final enquiry in provider.items)
          EnquiryCard(enquiry: enquiry, host: host),
        if (provider.hasMore)
          TextButton(
            onPressed: provider.isLoading ? null : () => provider.load(),
            child: Text(
              provider.isLoading ? 'Loading?' : 'Load more enquiries',
            ),
          ),
      ],
    );
  }
}
