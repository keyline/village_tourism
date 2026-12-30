import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../../models/listing_coordinates.dart';
import '../../providers/villager_content_provider.dart';
import '../../service/listing_device_location.dart';
import '../../widgets/app_selection_sheet.dart';
import 'listing_map_picker.dart';

class ListingLocationField extends StatefulWidget {
  const ListingLocationField({
    required this.value,
    required this.area,
    required this.required,
    required this.onChanged,
    this.tour = false,
    this.deviceLocation,
    super.key,
  });
  final ListingCoordinates? value;
  final Map<String, dynamic> area;
  final bool required;
  final bool tour;
  final ValueChanged<ListingCoordinates> onChanged;
  final ListingDeviceLocation? deviceLocation;

  @override
  State<ListingLocationField> createState() => _ListingLocationFieldState();
}

class _ListingLocationFieldState extends State<ListingLocationField> {
  bool _busy = false;
  bool _editing = false;
  String? _error;
  Future<Uint8List>? _preview;
  ListingCoordinates? _previewPoint;

  Future<void> _choose(
    FormFieldState<ListingCoordinates> field, {
    bool current = false,
  }) async {
    FocusScope.of(context).unfocus();
    if (widget.area['state_id'] == null || widget.area['district_id'] == null) {
      setState(() => _error = 'Choose a state and district first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final initial = current
          ? await (widget.deviceLocation ?? ListingDeviceLocation()).current()
          : widget.value;
      if (!mounted) return;
      final selected = await showAppSelectionSheet<ListingCoordinates>(
        context: context,
        enableDrag: false,
        builder: (context) => FractionallySizedBox(
          heightFactor: MediaQuery.sizeOf(context).height < 600 ? 1 : .85,
          child: ListingMapPicker(area: widget.area, initial: initial),
        ),
      );
      if (!mounted || selected == null) return;
      setState(() => _editing = false);
      field.didChange(selected);
      widget.onChanged(selected);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is StateError ? error.message.toString() : 'Could not find your location. Try again or choose the place on the map.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _manual(FormFieldState<ListingCoordinates> field) async {
    final lat = TextEditingController(
      text: widget.value?.latitude.toString() ?? '',
    );
    final lng = TextEditingController(
      text: widget.value?.longitude.toString() ?? '',
    );
    final form = GlobalKey<FormState>();
    final route = DialogRoute<ListingCoordinates>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter coordinates'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Use this option if you already know the exact coordinates.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('listing-latitude'),
                  controller: lat,
                  decoration: const InputDecoration(labelText: 'Latitude'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  validator: (value) {
                    final n = double.tryParse(value ?? '');
                    return n == null || !n.isFinite || n < -90 || n > 90
                        ? 'Enter a latitude from −90 to 90.'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('listing-longitude'),
                  controller: lng,
                  decoration: const InputDecoration(labelText: 'Longitude'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  validator: (value) {
                    final n = double.tryParse(value ?? '');
                    return n == null || !n.isFinite || n < -180 || n > 180
                        ? 'Enter a longitude from −180 to 180.'
                        : null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-manual-location'),
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  context,
                  ListingCoordinates(
                    double.parse(lat.text),
                    double.parse(lng.text),
                  ),
                );
              }
            },
            child: const Text('Confirm this location'),
          ),
        ],
      ),
    );
    final point = await Navigator.of(context).push(route);
    route.completed.then((_) {
      lat.dispose();
      lng.dispose();
    });
    if (!mounted || point == null) return;
    setState(() {
      _error = null;
      _editing = false;
    });
    field.didChange(point);
    widget.onChanged(point);
  }

  Widget _mapPreview({bool compact = false}) => SizedBox(
    key: const Key('listing-location-preview'),
    width: double.infinity,
    height: compact ? 96 : 110,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: FutureBuilder<Uint8List>(
        future: _preview,
        builder: (context, snapshot) {
          final unavailable = compact
              ? const Icon(Icons.map_outlined)
              : const Text('Map preview unavailable');
          if (!snapshot.hasData) {
            return ColoredBox(
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: .06),
              child: Center(
                child: compact
                    ? Tooltip(
                        message: snapshot.hasError
                            ? 'Map preview unavailable'
                            : 'Loading map preview',
                        child: const Icon(Icons.map_outlined),
                      )
                    : Text(
                        snapshot.hasError
                            ? 'Map preview unavailable'
                            : 'Loading map preview...',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
              ),
            );
          }
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Image.memory(
                  snapshot.data!,
                  fit: BoxFit.cover,
                  semanticLabel: 'Selected listing location. Choose Change to update the pin.',
                  errorBuilder: (_, _, _) => Center(child: unavailable),
                ),
              ),
              Transform.translate(
                offset: Offset(0, compact ? -9 : -12),
                child: Icon(
                  Icons.location_on,
                  size: compact ? 24 : 30,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final point = widget.value;
    if (point != null &&
        (_previewPoint?.latitude != point.latitude ||
            _previewPoint?.longitude != point.longitude)) {
      _previewPoint = point;
      _preview = context.read<VillagerContentProvider>().locationMap(point, 16);
    }
    return FormField<ListingCoordinates>(
      initialValue: widget.value,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => widget.required && value == null
          ? 'Choose and confirm the listing location.'
          : null,
      builder: (field) => Container(
        key: const Key('listing-location-card'),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: field.hasError
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (point != null && !_editing) ...[
              _mapPreview(compact: true),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(child: Text('Location selected')),
                  TextButton.icon(
                    key: const Key('listing-change-location'),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _editing = true),
                    icon: const Icon(
                      Icons.edit_location_alt_outlined,
                      size: 18,
                    ),
                    label: const Text('Change'),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Where is this place?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (point != null)
                    TextButton(
                      key: const Key('listing-collapse-location'),
                      onPressed: _busy
                          ? null
                          : () => setState(() => _editing = false),
                      child: const Text('Done'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                widget.tour
                    ? 'Choose the meeting / starting point for this tour.'
                    : 'Choose the exact location visitors should come to.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('listing-use-current-location'),
                onPressed: _busy ? null : () => _choose(field, current: true),
                icon: const Icon(Icons.my_location, size: 20),
                label: Text(_busy ? 'Please wait…' : 'Use my current location'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('listing-choose-map'),
                onPressed: _busy ? null : () => _choose(field),
                icon: const Icon(Icons.pin_drop_outlined, size: 20),
                label: Text(
                  widget.value == null
                      ? 'Choose on map'
                      : 'View / change location',
                ),
              ),
              if (widget.value != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Location selected')),
                  ],
                ),
                const SizedBox(height: 8),
                _mapPreview(),
              ],
              TextButton(
                key: const Key('listing-enter-coordinates'),
                onPressed: _busy ? null : () => _manual(field),
                child: const Text('Already have coordinates?'),
              ),
            ],
            if (_error != null || field.hasError)
              Text(
                _error ?? field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                semanticsLabel: _error ?? field.errorText,
              ),
          ],
        ),
      ),
    );
  }
}
