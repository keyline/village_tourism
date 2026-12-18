import 'package:flutter/material.dart';

import 'app_selection_sheet.dart';

class LocationPicker extends StatefulWidget {
  const LocationPicker({
    required this.title,
    required this.searchHint,
    required this.options,
    required this.selectedId,
    required this.icon,
    super.key,
  });

  final String title;
  final String searchHint;
  final Map<String, String> options;
  final String selectedId;
  final IconData icon;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyword = _searchController.text.trim().toLowerCase();
    final options = widget.options.entries
        .where((option) => option.value.toLowerCase().contains(keyword))
        .toList(growable: false);
    return AppSelectionSheet(
      title: widget.title,
      closeTooltip: 'Close location picker',
      searchField: TextField(
        key: const Key('location-search'),
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontSize: 13, height: 1.3),
        decoration: InputDecoration(
          hintText: widget.searchHint,
          prefixIcon: const Icon(Icons.search_rounded, size: 18),
          suffixIcon: keyword.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear location search',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                ),
        ),
      ),
      sliver: options.isEmpty
          ? SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No matches. Try another name.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
          : SliverList.builder(
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = option.key == widget.selectedId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      key: ValueKey('location-option-${option.key}'),
                      minTileHeight: 48,
                      leading: Icon(
                        widget.icon,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(option.value),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: Theme.of(context).colorScheme.primary,
                              size: 18,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, option.key),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
