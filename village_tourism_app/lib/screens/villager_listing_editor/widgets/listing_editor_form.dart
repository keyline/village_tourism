import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/villager_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/villager_onboarding_provider.dart';
import '../../../providers/villager_workspace_provider.dart';
import '../../../widgets/workspace_page.dart';
import '../listing_editor_values.dart';
import 'listing_editor_fields.dart';

class ListingEditorForm extends StatefulWidget {
  const ListingEditorForm({this.item, super.key});
  final VillagerListing? item;
  @override
  State<ListingEditorForm> createState() => _ListingEditorFormState();
}

class _ListingEditorFormState extends State<ListingEditorForm> {
  final _form = GlobalKey<FormState>();
  late final ListingEditorValues _values;
  late final int _version;
  late final bool _reactivating;
  bool _dirty = false;
  bool _submitting = false;
  bool _pickingPhotos = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _values = ListingEditorValues(
      widget.item?.listing,
      context.read<VillagerWorkspaceProvider>().categories,
    );
    _version = widget.item?.submissionVersion ?? 0;
    _reactivating = widget.item?.status == ListingApprovalStatus.retired;
  }

  @override
  void dispose() {
    _values.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_submitting) return;
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard changes?'),
          content: const Text('Your changes have not been submitted.'),
          actions: [
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    if (mounted) context.goNamed(AppRoutes.villagerListings);
  }

  void _change(VoidCallback update) => setState(() {
    update();
    _dirty = true;
    _error = null;
  });

  Future<void> _submit() async {
    if (_submitting || _pickingPhotos || !_form.currentState!.validate()) {
      return;
    }
    setState(() => _submitting = true);
    final registration = context
        .read<VillagerOnboardingProvider>()
        .application!
        .registration;
    final provider = context.read<VillagerWorkspaceProvider>();
    final details = _values.toListing(registration, provider.categories);
    final result = await provider.submit(
      details,
      id: widget.item?.listing.id,
      version: _version,
      reactivate: _reactivating,
    );
    if (!mounted) return;
    if (result.error != null) {
      setState(() {
        _error = result.error;
        _submitting = false;
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.goNamed(
      AppRoutes.villagerListingDetails,
      pathParameters: {AppRoutes.listingIdParameter: result.item!.listing.id},
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Listing submitted for review.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registration = context
        .watch<VillagerOnboardingProvider>()
        .application
        ?.registration;
    if (registration == null) return const SizedBox.shrink();
    return PopScope(
      canPop: !_dirty && !_submitting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: WorkspacePage(
        title: _reactivating
            ? 'Reactivate listing'
            : widget.item == null
            ? 'Create listing'
            : 'Edit listing',
        onBack: _leave,
        child: Form(
          key: _form,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: AbsorbPointer(
            absorbing: _submitting,
            child: ListingEditorFields(
              categories: context.watch<VillagerWorkspaceProvider>().categories,
              isSubmitting: _submitting,
              values: _values,
              registration: registration,
              item: widget.item,
              onChanged: _change,
              onPhotoBusyChanged: (value) =>
                  setState(() => _pickingPhotos = value),
              onSubmit: _submitting || _pickingPhotos ? null : _submit,
              error: _error,
            ),
          ),
        ),
      ),
    );
  }
}
