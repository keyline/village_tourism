import 'package:flutter/foundation.dart';

import 'tourist_listing.dart';

@immutable
class ContentSection {
  const ContentSection({
    required this.id,
    required this.label,
    this.counts = const {},
  });
  factory ContentSection.fromJson(Map<String, dynamic> json) => ContentSection(
    id: json['id'] as String,
    label: json['label'] as String,
    counts: Map<String, int>.from(json['counts'] as Map? ?? const {}),
  );
  final String id;
  final String label;
  final Map<String, int> counts;
}

@immutable
class ContentChoice {
  const ContentChoice({
    required this.value,
    required this.label,
    this.stateId,
    this.districtId,
  });
  factory ContentChoice.fromJson(Map<String, dynamic> json) => ContentChoice(
    value: json['value'] as String,
    label: json['label'] as String,
    stateId: json['state_id'] as int?,
    districtId: json['district_id'] as int?,
  );
  final String value;
  final String label;
  final int? stateId;
  final int? districtId;
}

@immutable
class ContentField {
  const ContentField({
    required this.name,
    required this.label,
    required this.kind,
    this.required = false,
    this.maxLength,
    this.maxWords,
    this.richText = false,
    this.options = const [],
    this.when = const {},
  });
  factory ContentField.fromJson(Map<String, dynamic> json) => ContentField(
    name: json['name'] as String,
    label: json['label'] as String,
    kind: json['kind'] as String,
    required: json['required'] as bool,
    maxLength: json['max_length'] as int?,
    maxWords: json['max_words'] as int?,
    richText: json['rich_text'] as bool? ?? false,
    options: (json['options'] as List)
        .map((item) => ContentChoice.fromJson(item as Map<String, dynamic>))
        .toList(),
    when: Map<String, String>.from(
      json['when'] is Map ? json['when'] as Map : const {},
    ),
  );
  final String name;
  final String label;
  final String kind;
  final bool required;
  final int? maxLength;
  final int? maxWords;
  final bool richText;
  final List<ContentChoice> options;
  final Map<String, String> when;
  bool visible(Map<String, dynamic> values) => when.entries.every(
    (entry) => values[entry.key]?.toString() == entry.value,
  );
}

@immutable
class ContentFormDefinition {
  const ContentFormDefinition({
    required this.module,
    required this.label,
    required this.fields,
    required this.villageRequired,
    this.defaults = const {},
    this._singularLabel,
  });
  factory ContentFormDefinition.fromJson(Map<String, dynamic> json) =>
      ContentFormDefinition(
        module: json['module'] as String,
        singularLabel: json['singular_label'] as String?,
        label: json['label'] as String,
        villageRequired: json['village_required'] as bool,
        defaults: Map<String, dynamic>.from(json['defaults'] as Map),
        fields: (json['fields'] as List)
            .map((item) => ContentField.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
  final String module;
  final String label;
  final String? _singularLabel;
  String get singularLabel => _singularLabel ?? label;
  final List<ContentField> fields;
  final bool villageRequired;
  final Map<String, dynamic> defaults;
}

@immutable
class ContentPhoto {
  const ContentPhoto({required this.id, this.description = ''});
  factory ContentPhoto.fromJson(Map<String, dynamic> json) => ContentPhoto(
    id: json['id'] as int,
    description: json['description'] as String? ?? '',
  );
  final int id;
  final String description;
}

enum ContentStatus {
  pending('Pending review'),
  approved('Approved'),
  deapproved('Changes required'),
  deactivated('Inactive');

  const ContentStatus(this.label);
  final String label;
}

@immutable
class VillagerContentRecord {
  const VillagerContentRecord({
    required this.id,
    required this.module,
    required this.name,
    required this.status,
    required this.version,
    required this.values,
    required this.updatedAt,
    this.photos = const [],
    this.displayValues = const {},
    this.descriptionHtml = '',
    this.preview,
  });
  factory VillagerContentRecord.fromJson(Map<String, dynamic> json) =>
      VillagerContentRecord(
        id: json['id'] as int,
        module: json['module'] as String,
        name: json['name'] as String,
        status: ContentStatus.values.byName(json['status'] as String),
        version: json['version'] as int,
        values: Map<String, dynamic>.from(json['values'] as Map),
        descriptionHtml: json['description_html'] as String? ?? '',
        preview: json['preview'] is Map
            ? TouristListing.fromJson({
                ...Map<String, dynamic>.from(json['preview'] as Map),
                'photos': [],
              }, Uri())
            : null,
        updatedAt: DateTime.parse(json['updated_at'] as String),
        displayValues: Map<String, String>.from(
          json['display_values'] as Map? ?? const {},
        ),
        photos: (json['photos'] as List)
            .map((item) => ContentPhoto.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
  final int id;
  final String module;
  final String name;
  final ContentStatus status;
  final int version;
  final Map<String, dynamic> values;
  final String descriptionHtml;
  final TouristListing? preview;
  final DateTime updatedAt;
  final List<ContentPhoto> photos;
  final Map<String, String> displayValues;
  String get locationLabel => ['village_ids', 'district_id', 'state_id']
      .map((key) => displayValues[key] ?? '')
      .where((value) => value.isNotEmpty)
      .join(', ');
}
