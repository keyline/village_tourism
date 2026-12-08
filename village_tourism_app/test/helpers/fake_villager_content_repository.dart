import 'dart:convert';
import 'dart:typed_data';

import 'package:setu/data/villager_content_repository.dart';
import 'package:setu/models/villager_content.dart';

const contentSections = [
  ContentSection(id: 'tours', label: 'Tours'),
  ContentSection(id: 'attractions', label: 'Attractions'),
  ContentSection(id: 'events', label: 'Events'),
  ContentSection(id: 'accommodations', label: 'Accommodations'),
  ContentSection(id: 'offerings', label: 'Offerings'),
  ContentSection(id: 'local-businesses', label: 'Local Businesses'),
];

class FakeVillagerContentRepository extends VillagerContentRepository {
  final Map<String, List<VillagerContentRecord>> items = {};
  Future<List<ContentSection>> Function(String)? modulesLoader;
  Future<ContentFormDefinition> Function(String, String)? optionsLoader;
  Future<VillagerContentRecord> Function(String, String, Map<String, dynamic>)?
  saver;
  final List<String> calls = [];
  final List<Map<String, dynamic>> submissions = [];
  int _nextId = 1;

  @override
  Future<List<ContentSection>> fetchModules(String token) async {
    calls.add('modules:$token');
    if (modulesLoader != null) return modulesLoader!(token);
    return [
      for (final section in contentSections)
        ContentSection(
          id: section.id,
          label: section.label,
          counts: {
            for (final status in ContentStatus.values)
              status.name: (items[section.id] ?? [])
                  .where((item) => item.status == status)
                  .length,
          },
        ),
    ];
  }

  @override
  Future<ContentFormDefinition> fetchOptions(
    String token,
    String module,
  ) async {
    calls.add('options:$module:$token');
    if (optionsLoader != null) return optionsLoader!(token, module);
    return contentDefinition(module);
  }

  @override
  Future<List<VillagerContentRecord>> fetchRecords(
    String token,
    String module,
  ) async => List.of(items[module] ?? []);
  @override
  Future<VillagerContentRecord> fetchRecord(
    String token,
    String module,
    int id,
  ) async => items[module]!.firstWhere((item) => item.id == id);

  @override
  Future<VillagerContentRecord> save(
    String token,
    String module,
    Map<String, dynamic> values, {
    int? id,
    int? version,
    bool reactivate = false,
    List<String> photos = const [],
    List<String> photoDescriptions = const [],
    List<int> removedPhotoIds = const [],
    Map<int, String> existingPhotoDescriptions = const {},
  }) async {
    if (saver != null) return saver!(token, module, values);
    submissions.add({
      ...values,
      'module': module,
      'version': version,
      'reactivate': reactivate,
    });
    final old = items[module]?.where((item) => item.id == id).firstOrNull;
    final record = VillagerContentRecord(
      id: id ?? _nextId++,
      module: module,
      name: values['name'] as String,
      status: ContentStatus.pending,
      version: (version ?? 0) + 1,
      values: Map.of(values),
      updatedAt: DateTime(2026, 12, 7),
      photos: [
        ...?old?.photos.where((photo) => !removedPhotoIds.contains(photo.id)),
        for (var index = 0; index < photos.length; index++)
          ContentPhoto(
            id: 100 + index,
            description: index < photoDescriptions.length
                ? photoDescriptions[index]
                : '',
          ),
      ],
    );
    (items[module] ??= []).removeWhere((item) => item.id == record.id);
    items[module]!.add(record);
    return record;
  }

  @override
  Future<VillagerContentRecord> deactivate(
    String token,
    VillagerContentRecord record,
  ) async {
    final inactive = VillagerContentRecord(
      id: record.id,
      module: record.module,
      name: record.name,
      status: ContentStatus.deactivated,
      version: record.version + 1,
      values: record.values,
      updatedAt: record.updatedAt,
      photos: record.photos,
    );
    items[record.module]!.removeWhere((item) => item.id == record.id);
    items[record.module]!.add(inactive);
    return inactive;
  }

  @override
  Future<Uint8List> photo(
    String token,
    String module,
    int id,
    int photoId,
  ) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j2woAAAAASUVORK5CYII=',
  );
}

ContentFormDefinition contentDefinition(String module) {
  final label = contentSections.firstWhere((item) => item.id == module).label;
  const categories = [
    ContentChoice(value: '1', label: 'Event'),
    ContentChoice(value: '2', label: 'Product'),
    ContentChoice(value: '3', label: 'Service'),
    ContentChoice(value: '4', label: 'Accommodation'),
  ];
  final fields = <ContentField>[
    const ContentField(
      name: 'name',
      label: 'Name',
      kind: 'text',
      required: true,
      maxLength: 150,
    ),
    if (!['tours', 'attractions', 'events', 'offerings'].contains(module))
      const ContentField(
        name: 'category_id',
        label: 'Listing category type',
        kind: 'select',
        required: true,
        options: categories,
      ),
    if (['tours', 'attractions'].contains(module))
      const ContentField(
        name: 'short_description',
        label: 'Short description',
        kind: 'textarea',
        required: true,
        maxLength: 500,
      ),
    if (module != 'accommodations')
      const ContentField(
        name: 'description',
        label: 'Description',
        kind: 'textarea',
        required: true,
        maxLength: 10000,
      ),
    if (module == 'tours')
      const ContentField(
        name: 'community_ids',
        label: 'Communities',
        kind: 'multi',
        options: [ContentChoice(value: '1', label: 'Community artisans')],
      ),
    if (['tours', 'attractions', 'events'].contains(module))
      ContentField(
        name: 'types',
        label: 'Type',
        kind: 'multi',
        required: true,
        options: [
          ContentChoice(
            value: module == 'tours'
                ? 'Craft'
                : module == 'attractions'
                ? 'Natural Heritage'
                : 'Festival',
            label: module == 'tours'
                ? 'Craft'
                : module == 'attractions'
                ? 'Natural Heritage'
                : 'Festival',
          ),
        ],
      ),
    if (module == 'tours') ...[
      const ContentField(name: 'latitude', label: 'Latitude', kind: 'number'),
      const ContentField(name: 'longitude', label: 'Longitude', kind: 'number'),
    ],
    if (module == 'events') ...[
      const ContentField(
        name: 'time_mode',
        label: 'Event schedule',
        kind: 'select',
        required: true,
        options: [
          ContentChoice(value: 'dates', label: 'Dates'),
          ContentChoice(value: 'months', label: 'Months'),
        ],
      ),
      const ContentField(
        name: 'from_date',
        label: 'From date',
        kind: 'date',
        required: true,
        when: {'time_mode': 'dates'},
      ),
      const ContentField(
        name: 'to_date',
        label: 'To date',
        kind: 'date',
        required: true,
        when: {'time_mode': 'dates'},
      ),
      const ContentField(
        name: 'from_month',
        label: 'From month',
        kind: 'select',
        required: true,
        when: {'time_mode': 'months'},
        options: [ContentChoice(value: '1', label: 'January')],
      ),
      const ContentField(
        name: 'to_month',
        label: 'To month',
        kind: 'select',
        required: true,
        when: {'time_mode': 'months'},
        options: [ContentChoice(value: '2', label: 'February')],
      ),
      const ContentField(
        name: 'contact_number',
        label: 'Contact number',
        kind: 'phone',
      ),
      const ContentField(name: 'email', label: 'Email', kind: 'email'),
    ],
    if (module == 'accommodations') ...[
      const ContentField(
        name: 'accommodation_type_id',
        label: 'Accommodation type',
        kind: 'select',
        required: true,
        options: [ContentChoice(value: '1', label: 'Homestay')],
      ),
      const ContentField(
        name: 'taluka_id',
        label: 'Taluka',
        kind: 'select',
        required: true,
        options: [
          ContentChoice(
            value: '1',
            label: 'Jeypore',
            stateId: 21,
            districtId: 42,
          ),
        ],
      ),
      const ContentField(
        name: 'contact_numbers',
        label: 'Contact numbers (one per line)',
        kind: 'contacts',
      ),
    ],
    if (['offerings', 'local-businesses'].contains(module))
      const ContentField(
        name: 'offering_type_ids',
        label: 'Offering types',
        kind: 'multi',
        required: true,
        options: [
          ContentChoice(value: '1', label: 'Handmade crafts'),
          ContentChoice(value: '2', label: 'Community guiding'),
        ],
      ),
    if (module == 'offerings') ...[
      const ContentField(
        name: 'location_text',
        label: 'Location details',
        kind: 'text',
        required: true,
        maxLength: 255,
      ),
      const ContentField(name: 'link', label: 'Link', kind: 'url'),
    ],
    if (module == 'local-businesses') ...[
      const ContentField(
        name: 'product_category_ids',
        label: 'Product categories',
        kind: 'multi',
        required: true,
        options: [ContentChoice(value: '1', label: 'Handloom')],
      ),
      const ContentField(
        name: 'contact_person',
        label: 'Contact person',
        kind: 'text',
        required: true,
      ),
      const ContentField(
        name: 'contact_number',
        label: 'Contact number',
        kind: 'phone',
        required: true,
      ),
    ],
    if (['events', 'local-businesses'].contains(module))
      const ContentField(name: 'website', label: 'Website', kind: 'url'),
    const ContentField(
      name: 'youtube_video_urls',
      label: 'YouTube videos',
      kind: 'videos',
      maxLength: 5,
    ),
  ];
  return ContentFormDefinition(
    module: module,
    label: label,
    fields: fields,
    villageRequired: module != 'accommodations',
    defaults: {
      if (!['tours', 'attractions', 'events', 'offerings'].contains(module))
        'category_id': module == 'events'
            ? 1
            : module == 'accommodations'
            ? 4
            : ['tours', 'offerings'].contains(module)
            ? 3
            : 2,
      'time_mode': 'dates',
    },
  );
}
