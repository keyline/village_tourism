import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/villager_listing.dart';

class ListingEventFields extends StatelessWidget {
  const ListingEventFields({
    required this.venue,
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
    super.key,
  });
  final TextEditingController venue;
  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime?> onEndChanged;

  Future<void> _choose(
    BuildContext context,
    DateTime? current,
    ValueChanged<DateTime> onChanged,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final initial = current != null && current.isAfter(now)
        ? current
        : now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateUtils.dateOnly(now),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time != null && context.mounted) {
      onChanged(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 12),
      TextFormField(
        style: Theme.of(context).textTheme.bodyMedium,
        key: const Key('listing-venue'),
        controller: venue,
        maxLength: 160,
        decoration: const InputDecoration(
          labelText: 'Event location',
          hintText: 'Venue and a nearby landmark',
          errorMaxLines: 3,
        ),
        validator: VillagerListing.validateVenue,
      ),
      FormField<DateTime>(
        key: ValueKey(start),
        initialValue: start,
        validator: (value) => value == null || !value.isAfter(DateTime.now())
            ? 'Choose a future event date and time.'
            : null,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('listing-start'),
              onPressed: () => _choose(context, start, onStartChanged),
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                start == null
                    ? 'Choose start date & time'
                    : DateFormat('d MMM yyyy · h:mm a').format(start!),
              ),
            ),
            if (field.hasError)
              Text(
                field.errorText!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        key: const Key('listing-end'),
        onPressed: () => _choose(context, end ?? start, onEndChanged),
        icon: const Icon(Icons.schedule_rounded, size: 18),
        label: Text(
          end == null
              ? 'Add end date & time (optional)'
              : 'Ends ${DateFormat('d MMM yyyy · h:mm a').format(end!)}',
        ),
      ),
      if (end != null)
        TextButton(
          onPressed: () => onEndChanged(null),
          child: const Text('Remove end time'),
        ),
    ],
  );
}
