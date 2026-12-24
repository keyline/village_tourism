import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/location_repository.dart';
import '../../models/villager_content.dart';
import '../../navigator/app_routes.dart';
import '../../providers/village_directory_provider.dart';
import '../../providers/villager_content_provider.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../service/api_error.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'content_editor_values.dart';
import 'content_form_field.dart';
import 'content_location_fields.dart';
import 'content_photo_fields.dart';
import 'listing_location_field.dart';

class VillagerContentEditorScreen extends StatefulWidget {
  const VillagerContentEditorScreen({
    required this.module,
    this.recordId,
    super.key,
  });
  final String module;
  final int? recordId;
  @override
  State<VillagerContentEditorScreen> createState() =>
      _VillagerContentEditorScreenState();
}

class _VillagerContentEditorScreenState
    extends State<VillagerContentEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final _provider = context.read<VillagerContentProvider>();
  late final VillageDirectoryProvider _directory;
  ContentEditorValues? _values;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _photoBusy = false;
  bool _dirty = false;
  bool _leaving = false;
  static const _common = [
    'name',
    'category_id',
    'short_description',
    'description',
  ];

  @override
  void initState() {
    super.initState();
    _directory = VillageDirectoryProvider(context.read<LocationRepository>())
      ..addListener(_directoryChanged);
    Future.microtask(_load);
  }

  void _directoryChanged() {
    if (mounted) setState(() {});
  }

  void _changed() {
    if (mounted) {
      setState(() {
        _dirty = true;
        _error = null;
      });
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final definition = await _provider.options(widget.module);
      final original = widget.recordId == null
          ? null
          : await _provider.record(widget.module, widget.recordId!);
      if (!mounted) return;
      await _directory.load(selectDefaultState: false);
      if (!mounted) return;
      final registration = context.read<VillagerOnboardingProvider>().draft;
      final stateId = original?.values['state_id'] ?? registration?.stateId;
      final districtId =
          original?.values['district_id'] ?? registration?.districtId;
      final villageIds =
          (original?.values['village_ids'] as List?)
              ?.map((id) => id.toString())
              .toSet() ??
          {if (registration?.village != null) registration!.village!.id};
      final state = _directory.states
          .where(
            (state) => stateId == null
                ? state.id == registration?.state?.id
                : state.databaseId == stateId,
          )
          .firstOrNull;
      if (state != null) {
        await _directory.selectState(state.id);
        if (!mounted) return;
        _directory.selectDistrict(districtId?.toString());
        for (final id in villageIds) {
          _directory.setVillageSelected(id, true);
        }
      }
      _values?.dispose();
      _values = ContentEditorValues(definition, original);
    } catch (error) {
      if (mounted) _error = apiErrorMessage(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshChoices() async {
    if (_saving || _photoBusy || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final definition = await _provider.options(widget.module);
      if (!mounted) return;
      await _directory.refresh();
      if (!mounted) return;
      final values = _values!;
      values.definition = definition;
      for (final field in definition.fields) {
        final available = field.options
            .where(
              (option) =>
                  option.districtId == null ||
                  (option.districtId ==
                          int.tryParse(_directory.district ?? '') &&
                      option.stateId == _directory.state?.databaseId),
            )
            .map((option) => option.value)
            .toSet();
        if (field.kind == 'select' &&
            !available.contains(values.selections[field.name]?.toString())) {
          values.selections[field.name] = null;
        }
        if (field.kind == 'multi') {
          values.selections[field.name] =
              (values.selections[field.name] as List? ?? [])
                  .where((value) => available.contains(value.toString()))
                  .toList();
        }
      }
    } catch (error) {
      if (mounted) _error = apiErrorMessage(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _leave() async {
    if (_saving || _photoBusy || _leaving) return;
    _leaving = true;
    final leave =
        !_dirty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Discard changes?'),
                content: const Text('Your unsaved changes will be lost.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep editing'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Discard'),
                  ),
                ],
              ),
            ) ==
            true;
    _leaving = false;
    if (!mounted || !leave) return;
    setState(() => _dirty = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.goNamed(
          AppRoutes.villagerContentSection,
          pathParameters: {'module': widget.module},
        );
      }
    });
  }

  Future<void> _submit() async {
    if (_saving ||
        _photoBusy ||
        _directory.isLoading ||
        !_form.currentState!.validate()) {
      return;
    }
    final values = _values!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _provider.save(
        widget.module,
        values.payload(_directory),
        original: values.original,
        photos: values.photos,
        photoDescriptions: values.photos
            .map((photo) => values.newDescriptions[photo]!.text.trim())
            .toList(),
        removedPhotoIds: values.removedPhotoIds.toList(),
        existingPhotoDescriptions: {
          for (final photo in values.existingPhotos)
            photo.id: values.existingDescriptions[photo.id]!.text.trim(),
        },
      );
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _saving = false;
      });
      context.goNamed(
        AppRoutes.villagerContentSection,
        pathParameters: {'module': widget.module},
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Submitted for review. Your listing stays hidden until approved.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(error);
          _saving = false;
        });
      }
    }
  }

  Widget _field(ContentField field) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: KeyedSubtree(
      key: Key('content-${field.name}'),
      child: ContentFormField(
        field: field,
        controller:
            _values!.controllers[field.name] ?? _values!.emptyController,
        value: _values!.selections[field.name],
        districtId: int.tryParse(_directory.district ?? ''),
        stateId: _directory.state?.databaseId,
        onChanged: (value) {
          if (['select', 'multi', 'videos'].contains(field.kind)) {
            _values!.selections[field.name] = value;
          }
          _changed();
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final values = _values;
    final fields =
        values?.fields
            .where((field) => field.visible(values.current))
            .toList() ??
        const <ContentField>[];
    final talukaField = fields
        .where((field) => field.name == 'taluka_id')
        .firstOrNull;
    return PopScope(
      canPop: !_dirty && !_saving && !_photoBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: WorkspacePage(
        title: values == null
            ? 'Listing details'
            : '${values.original?.status == ContentStatus.deactivated
                  ? 'Reactivate'
                  : widget.recordId == null
                  ? 'Create'
                  : 'Edit'} ${values.definition.singularLabel.toLowerCase()}',
        onBack: _leave,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : values == null
            ? WorkspaceBody(
                children: [
                  Text(_error ?? 'Could not load listing options.'),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              )
            : Form(
                key: _form,
                child: AbsorbPointer(
                  absorbing: _saving || _photoBusy,
                  child: WorkspaceBody(
                    children: [
                      Text(
                        'New listings and edits stay hidden until the SETU team approves them.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (values.original != null) ...[
                        const SizedBox(height: 8),
                        Text('Status: ${values.original!.status.label}'),
                      ],
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: _saving ? null : _refreshChoices,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Refresh choices'),
                      ),
                      for (final field in fields.where(
                        (field) => _common.contains(field.name),
                      ))
                        _field(field),
                      ContentLocationFields(
                        showState:
                            values.original != null ||
                            _directory.state == null ||
                            _directory.state?.id !=
                                context
                                    .watch<VillagerOnboardingProvider>()
                                    .draft
                                    ?.state
                                    ?.id,
                        talukaField: talukaField == null
                            ? null
                            : _field(talukaField),
                        directory: _directory,
                        villageRequired: values.definition.villageRequired,
                        onChanged: _changed,
                        onParentChanged: () {
                          values.selections['taluka_id'] = null;
                          values.coordinates = null;
                          _changed();
                        },
                      ),
                      if (widget.module != 'offerings' &&
                          widget.module != 'local-businesses')
                        ListingLocationField(
                          key: ValueKey(
                            'listing-point-${_directory.state?.id}-${_directory.district}',
                          ),
                          value: values.coordinates,
                          required:
                              values.original == null ||
                              values.original?.values['latitude'] != null ||
                              values.coordinates != null,
                          tour: widget.module == 'tours',
                          area: {
                            'state_id': _directory.state?.databaseId,
                            'district_id': int.tryParse(
                              _directory.district ?? '',
                            ),
                            if (_directory.selectedVillages.isNotEmpty)
                              'village_id': int.parse(
                                _directory.selectedVillages.first.id,
                              ),
                            if (values.selections['taluka_id'] != null)
                              'taluka_id': values.selections['taluka_id'],
                          },
                          onChanged: (point) {
                            values.coordinates = point;
                            _changed();
                          },
                        ),
                      for (final field in fields.where(
                        (field) =>
                            !_common.contains(field.name) &&
                            field.name != 'taluka_id' &&
                            field.name != 'youtube_video_urls',
                      ))
                        _field(field),
                      ContentPhotoFields(
                        values: values,
                        onChanged: _changed,
                        onBusyChanged: (value) {
                          if (mounted) setState(() => _photoBusy = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      for (final field in fields.where(
                        (field) => field.name == 'youtube_video_urls',
                      ))
                        _field(field),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        key: const Key('submit-content'),
                        onPressed: _saving || _photoBusy || _directory.isLoading
                            ? null
                            : _submit,
                        child: Text(
                          _saving
                              ? 'Submitting...'
                              : values.original?.status ==
                                    ContentStatus.deactivated
                              ? 'Reactivate for review'
                              : 'Submit for review',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _saving ? null : _leave,
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _directory.removeListener(_directoryChanged);
    _directory.dispose();
    _values?.dispose();
    super.dispose();
  }
}
