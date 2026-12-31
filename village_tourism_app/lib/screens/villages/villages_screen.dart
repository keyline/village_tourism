import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/tourist_catalog_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/tourist_location_selection.dart';

class VillagesScreen extends StatefulWidget {
  const VillagesScreen({super.key});
  @override
  State<VillagesScreen> createState() => _VillagesScreenState();
}

class _VillagesScreenState extends State<VillagesScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final words = _search.text.trim().toLowerCase();
    final villages = directory.villages
        .where(
          (village) =>
              village.hasListings && village.name.toLowerCase().contains(words),
        )
        .toList();
    return HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
        title: const Text(
          'Discover villages',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: RefreshIndicator(
              onRefresh: directory.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        key: const Key('catalog-state'),
                        label: Text(directory.state?.label ?? 'Choose state'),
                        onPressed: directory.isLoading
                            ? null
                            : () => chooseTouristCatalogLocation(
                                context,
                                'state',
                              ),
                      ),
                      ActionChip(
                        key: const Key('catalog-district'),
                        label: Text(
                          directory.districtRecord?.name ??
                              (directory.state == null
                                  ? 'Choose district'
                                  : 'All districts'),
                        ),
                        onPressed:
                            directory.isLoading || directory.state == null
                            ? null
                            : () => chooseTouristCatalogLocation(
                                context,
                                'district',
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search village names',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (directory.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (directory.error != null) ...[
                    Text(directory.error!),
                    TextButton(
                      onPressed: directory.retry,
                      child: const Text('Retry'),
                    ),
                  ] else if (directory.state == null)
                    const Text('Choose a state to browse villages.')
                  else if (villages.isEmpty) ...[
                    const Text('No villages found'),
                    TextButton(
                      onPressed: () => setState(() => _search.clear()),
                      child: const Text('Clear search'),
                    ),
                  ] else ...[
                    Text(
                      '${villages.length} ${villages.length == 1 ? 'village' : 'villages'} in ${directory.districtRecord?.name ?? directory.state!.label}',
                    ),
                    const SizedBox(height: 8),
                    for (final village in villages)
                      Card(
                        child: ListTile(
                          title: Text(village.name),
                          subtitle: Text(
                            '${village.district}, ${village.state.label}',
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          onTap: () async {
                            await catalog.browseVillage(village.id);
                            if (context.mounted) {
                              context.pushReplacementNamed(AppRoutes.search);
                            }
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
