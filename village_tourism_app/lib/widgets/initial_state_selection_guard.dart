import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_session_provider.dart';
import '../providers/tourist_catalog_provider.dart';
import '../models/tourism_state.dart';
import '../theme/heritage_theme.dart';
import 'artwork_image.dart';

class InitialStateSelectionGuard extends StatefulWidget {
  const InitialStateSelectionGuard({required this.child, super.key});

  final Widget child;

  @override
  State<InitialStateSelectionGuard> createState() =>
      _InitialStateSelectionGuardState();
}

class _InitialStateSelectionGuardState
    extends State<InitialStateSelectionGuard> {
  String? _selected;
  String? _error;
  bool _saving = false;

  Future<void> _continue(String stateId) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context
          .read<TouristCatalogProvider>()
          .completeInitialStateSelection(stateId);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your state. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final blocked =
        !context.watch<AppSessionProvider>().isVillager &&
        catalog.requiresInitialStateSelection;
    final directory = catalog.directory;
    final selected = directory.states.any((state) => state.id == _selected)
        ? _selected
        : null;
    final text = Theme.of(context).textTheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: blocked,
          child: TickerMode(enabled: !blocked, child: widget.child),
        ),
        if (blocked)
          HeritageScaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.spa_outlined,
                          size: 44,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Choose your state',
                          style: text.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Discover villages and local experiences in your preferred state. You can change this later in Filters.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        if (catalog.isRestoringLocation || directory.isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (directory.states.isEmpty) ...[
                          Text(
                            directory.error ??
                                'No states are available right now.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: directory.retry,
                            child: const Text('Try again'),
                          ),
                        ] else ...[
                          GridView.builder(
                            key: const Key('initial-state-grid'),
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent:
                                      186 +
                                      MediaQuery.textScalerOf(context)
                                          .scale(24),
                                ),
                            itemCount: directory.states.length,
                            itemBuilder: (context, index) {
                              final state = directory.states[index];
                              return _StateSelectionCard(
                                key: ValueKey('initial-state-${state.id}'),
                                state: state,
                                selected: selected == state.id,
                                onTap: _saving
                                    ? null
                                    : () =>
                                          setState(() => _selected = state.id),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          if (_error != null) ...[
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          FilledButton(
                            onPressed: selected == null || _saving
                                ? null
                                : () => _continue(selected),
                            child: Text(_saving ? 'Saving...' : 'Continue'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StateSelectionCard extends StatelessWidget {
  const _StateSelectionCard({
    required this.state,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final TourismState state;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final region = HeritageRegion.fromState(state.label);
    final artwork = region.headerAsset;
    return Semantics(
      selected: selected,
      child: Material(
        color: region.backgroundColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: region.primaryColor.withValues(alpha: selected ? 1 : .22),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 28),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: ExcludeSemantics(
                        child: artwork == null
                            ? Icon(
                                Icons.location_on_outlined,
                                size: 56,
                                color: region.primaryColor,
                              )
                            : ArtworkImage(artwork, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 20),
                    child: Text(
                      state.label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: region.primaryColor),
                    ),
                  ),
                  if (region != HeritageRegion.neutral)
                    HeritageIdentity(
                      region: region,
                      child: const HeritageBorder(),
                    ),
                ],
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 20,
                  color: region.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
