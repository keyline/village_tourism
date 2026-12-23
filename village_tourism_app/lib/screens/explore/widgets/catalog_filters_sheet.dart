import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';
import '../../../widgets/tourist_location_selection.dart';

class CatalogFiltersSheet extends StatelessWidget {
  const CatalogFiltersSheet({required this.onReset, super.key});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final text = Theme.of(context).textTheme;
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 6),
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: .4),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filters',
                      style: isJharkhand
                          ? text.titleLarge?.copyWith(fontSize: 20)
                          : text.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: onReset,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Text('Location', style: text.titleSmall),
                  const SizedBox(height: 8),
                  for (final field in [
                    (
                      kind: 'state',
                      label: 'State',
                      value: directory.state?.label ?? 'Choose state',
                      enabled: !directory.isLoading,
                    ),
                    (
                      kind: 'district',
                      label: 'District',
                      value: directory.districtRecord?.name ?? 'All districts',
                      enabled: !directory.isLoading && directory.state != null,
                    ),
                    (
                      kind: 'village',
                      label: 'Village',
                      value: directory.village?.name ?? 'All villages',
                      enabled: directory.canSelectVillage,
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        key: Key('catalog-${field.kind}'),
                        enabled: field.enabled,
                        dense: true,
                        minTileHeight: 56,
                        minVerticalPadding: 6,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          field.label,
                          style: text.labelSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                            color: AppColors.forTheme(context, AppColors.muted),
                          ),
                        ),
                        subtitle: Text(
                          field.value,
                          style: text.bodyMedium?.copyWith(
                            fontSize: 13,
                            fontWeight: isJharkhand
                                ? FontWeight.w500
                                : FontWeight.w600,
                            height: 1.3,
                            color: field.enabled
                                ? AppColors.forTheme(context, AppColors.ink)
                                : AppColors.forTheme(context, AppColors.muted),
                          ),
                        ),
                        trailing: Icon(
                          Icons.expand_more,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onTap: () =>
                            chooseTouristCatalogLocation(context, field.kind),
                      ),
                    ),
                  if (directory.isLoading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (directory.state == null)
                    Text(
                      'Choose a state to narrow down districts and villages.',
                      style: text.bodySmall,
                    ),
                  if (directory.error != null) ...[
                    Text(directory.error!, style: text.bodySmall),
                    TextButton(
                      onPressed: directory.retry,
                      child: const Text('Retry locations'),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text('Sort by', style: text.titleSmall),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('catalog-sort-${catalog.sort}'),
                    initialValue: catalog.sort,
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(6),
                    dropdownColor: Theme.of(context).cardTheme.color,
                    menuMaxHeight: 280,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                    ),
                    iconEnabledColor: Theme.of(context).colorScheme.primary,
                    style: text.bodyMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      constraints: BoxConstraints(minHeight: 48),
                    ),
                    items: [
                      if (catalog.nearMe)
                        const DropdownMenuItem(
                          value: 'nearest',
                          child: Text('Nearest first (within 50 km)'),
                        ),
                      if (!catalog.usesCurrentLocation)
                        const DropdownMenuItem(
                          value: 'newest',
                          child: Text('Recently updated'),
                        ),
                      const DropdownMenuItem(
                        value: 'name',
                        child: Text('Name (A-Z)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) catalog.setSort(value);
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: FilledButton(
                key: const Key('catalog-show-listings'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  catalog.isLoading
                      ? 'Show listings'
                      : 'Show ${catalog.total} ${catalog.total == 1 ? 'listing' : 'listings'}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
