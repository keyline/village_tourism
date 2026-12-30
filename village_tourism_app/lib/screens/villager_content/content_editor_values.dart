import 'package:flutter/material.dart';

import '../../models/villager_content.dart';
import '../../models/listing_coordinates.dart';
import '../../providers/village_directory_provider.dart';
import 'rich_description_controller.dart';

class ContentEditorValues {
  ContentEditorValues(this.definition, this.original) {
    selections.addAll({...definition.defaults, ...?original?.values});
    final lat = double.tryParse(original?.values['latitude']?.toString() ?? '');
    final lng = double.tryParse(
      original?.values['longitude']?.toString() ?? '',
    );
    if (lat != null && lng != null) {
      final point = ListingCoordinates(lat, lng);
      if (point.isValid) coordinates = point;
    }
    for (final field in definition.fields) {
      if (!['multi', 'select', 'videos'].contains(field.kind)) {
        final value = selections[field.name];
        controllers[field.name] = field.richText
            ? RichDescriptionController(
                html: original?.descriptionHtml ?? '',
                plainText: value?.toString() ?? '',
              )
            : TextEditingController(
                text: field.kind == 'contacts'
                    ? (value as List? ?? const []).join('\n')
                    : value?.toString() ?? '',
              );
      }
    }
    for (final photo in original?.photos ?? const <ContentPhoto>[]) {
      existingDescriptions[photo.id] = TextEditingController(
        text: photo.description,
      );
    }
  }
  ContentFormDefinition definition;
  final VillagerContentRecord? original;
  ListingCoordinates? coordinates;
  final Map<String, dynamic> selections = {};
  final Map<String, TextEditingController> controllers = {};
  final Map<int, TextEditingController> existingDescriptions = {};
  final Map<String, TextEditingController> newDescriptions = {};
  final Set<int> removedPhotoIds = {};
  List<String> photos = [];
  final emptyController = TextEditingController();

  Iterable<ContentField> get fields =>
      definition.fields.where((field) => field.name != 'category_id');

  Map<String, dynamic> get current => {
    ...selections,
    for (final entry in controllers.entries) entry.key: entry.value.text,
  };
  List<ContentPhoto> get existingPhotos =>
      (original?.photos ?? const <ContentPhoto>[])
          .where((photo) => !removedPhotoIds.contains(photo.id))
          .toList();
  void selectPhotos(List<String> updated) {
    for (final value in photos.where((value) => !updated.contains(value))) {
      newDescriptions.remove(value)?.dispose();
    }
    for (final value in updated) {
      newDescriptions.putIfAbsent(value, TextEditingController.new);
    }
    photos = updated;
  }

  Map<String, dynamic> payload(VillageDirectoryProvider directory) {
    final values = current;
    return {
      for (final field in fields.where((field) => field.visible(values)))
        field.name: switch (field.kind) {
          'multi' || 'videos' => selections[field.name] ?? [],
          'select' =>
            selections[field.name]?.toString().isEmpty == true
                ? null
                : selections[field.name],
          'contacts' =>
            controllers[field.name]!.text
                .split(RegExp(r'[,\n]'))
                .map((value) => value.trim())
                .where((value) => value.isNotEmpty)
                .toList(),
          'number' => num.tryParse(controllers[field.name]!.text.trim()),
          _ =>
            controllers[field.name]!.text.trim().isEmpty && !field.required
                ? null
                : controllers[field.name]!.text.trim(),
        },
      'state_id': directory.state?.databaseId,
      if (definition.module != 'offerings' &&
          definition.module != 'local-businesses' &&
          coordinates != null) ...{
        'latitude': coordinates!.latitude,
        'longitude': coordinates!.longitude,
      },
      'district_id': int.tryParse(directory.district ?? ''),
      'village_ids': directory.selectedVillages
          .map((village) => int.parse(village.id))
          .toList(),
    };
  }

  void dispose() {
    for (final controller in [
      ...controllers.values,
      ...existingDescriptions.values,
      ...newDescriptions.values,
      emptyController,
    ]) {
      controller.dispose();
    }
  }
}
