import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/demo_listings.dart';
import '../data/villager_listing_repository.dart';
import '../models/listing.dart';
import '../models/listing_category.dart';
import '../models/tourist_activity.dart';
import '../models/villager_listing.dart';
import '../service/api_error.dart';
import 'tourist_activity_provider.dart';
import 'villager_onboarding_provider.dart';

class VillagerWorkspaceProvider extends ChangeNotifier {
  VillagerWorkspaceProvider(
    this._session,
    this._activities, {
    required this._repository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _session.addListener(_sessionChanged);
    _activities.addListener(_notify);
    _sessionChanged();
  }

  final VillagerOnboardingProvider _session;
  final TouristActivityProvider _activities;
  final VillagerListingRepository _repository;
  final DateTime Function() _now;
  List<VillagerListing> _listings = [];
  final Set<String> _hiddenDemoIds = {};
  List<ListingCategory> _categories = [];
  String? _identity;
  String? _error;
  int _revision = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _saving = false;
  bool _loaded = false;

  bool get canManage => _session.isApproved;
  bool get canCreateListings => canManage && _session.draft?.village != null;
  bool get isLoading => _loading;
  bool get isSaving => _saving;
  bool get hasLoaded => _loaded;
  String? get error => _error;
  List<ListingCategory> get categories => List.unmodifiable(_categories);
  List<VillagerListing> get listings =>
      canManage ? List.unmodifiable(_listings) : const [];
  VillagerListing? listingById(String? id) =>
      listings.where((item) => item.listing.id == id).firstOrNull;
  Set<String> get _ownedIds => listings.map((item) => item.listing.id).toSet();

  // shortcut: Tourist requests and discovery are still demo data until their integration steps.
  List<TouristActivity> get received => canManage
      ? (_activities.receivedFor(_ownedIds).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
      : const [];
  TouristActivity? requestById(String? id) =>
      received.where((item) => item.id == id).firstOrNull;
  List<Listing> get publicListings {
    final managedIds = {
      ..._hiddenDemoIds,
      ..._listings.map((item) => item.listing.id),
    };
    return List.unmodifiable([
      ...demoListings.where((item) => !managedIds.contains(item.id)),
      if (canManage)
        ..._listings
            .where((item) => item.status == ListingApprovalStatus.approved)
            .map((item) => item.listing),
    ]);
  }

  void _sessionChanged() {
    final identity = canManage ? _session.accessToken : null;
    if (_identity != identity) {
      _revision++;
      _identity = identity;
      _listings = [];
      _categories = [];
      _loaded = false;
      _loading = false;
      _saving = false;
      _error = null;
      if (identity != null) scheduleMicrotask(refresh);
    }
    _notify();
  }

  Future<void> refresh() async {
    if (_disposed || !canManage || _identity == null || _loading || _saving) {
      return;
    }
    final revision = _revision;
    final token = _identity!;
    final phone = _session.verifiedPhone!;
    _loading = true;
    _error = null;
    _notify();
    try {
      final result = await Future.wait<Object>([
        _repository.fetchListings(token, phone),
        _repository.fetchCategories(),
      ]);
      if (!_current(revision)) return;
      _listings = List.of(result[0] as List<VillagerListing>)
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _categories = (result[1] as List<ListingCategory>)
          .where((category) => category.type != null)
          .toList();
      for (final item in _listings) {
        _updateDemoVisibility(item);
      }
      _loaded = true;
    } catch (error) {
      if (_current(revision)) _failure(error);
    } finally {
      if (_current(revision)) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<({VillagerListing? item, String? error})> submit(
    Listing details, {
    String? id,
    int? version,
    bool reactivate = false,
  }) async {
    if (!canManage || _identity == null) {
      return (
        item: null,
        error: 'Your enterprise profile must be approved first.',
      );
    }
    if (_loading || _saving || !_loaded) {
      return (
        item: null,
        error: 'Wait for your listings and categories to load.',
      );
    }
    final original = listingById(id);
    if (id != null &&
        (original == null ||
            (original.status == ListingApprovalStatus.retired) != reactivate)) {
      return (item: null, error: 'This listing cannot be edited.');
    }
    if (original != null && original.listing.type != details.type) {
      return (item: null, error: 'Create a new listing to use another type.');
    }
    final error =
        VillagerListing.validateSubmission(
          details,
          _session.application!.registration,
          _now(),
        ) ??
        (!_categories.any(
              (item) =>
                  item.id == details.categoryId && item.type == details.type,
            )
            ? 'Select an available category.'
            : null) ??
        (details.photos.any((photo) => !photo.startsWith('assets/'))
            ? 'Choose sample photos for now. Photo uploads are not available yet.'
            : null);
    if (error != null) return (item: null, error: error);
    final revision = _revision;
    _saving = true;
    _notify();
    try {
      final item = await _repository.save(
        _identity!,
        _session.verifiedPhone!,
        details,
        id: id,
        version: version ?? original?.submissionVersion ?? 0,
        reactivate: reactivate,
      );
      if (!_current(revision)) {
        return (item: null, error: 'This session has ended.');
      }
      _replace(item);
      return (item: item, error: null);
    } catch (error) {
      if (_current(revision)) _failure(error);
      return (item: null, error: _error ?? 'This session has ended.');
    } finally {
      if (_current(revision)) {
        _saving = false;
        _notify();
      }
    }
  }

  Future<String?> deactivate(String id) async {
    final original = listingById(id);
    if (!canManage || _identity == null || original == null) {
      return 'This listing is unavailable.';
    }
    if (_saving || _loading) return 'Please wait for the current request.';
    if (original.status == ListingApprovalStatus.retired) {
      return 'This listing is already inactive.';
    }
    final revision = _revision;
    _saving = true;
    _notify();
    try {
      final item = await _repository.deactivate(
        _identity!,
        _session.verifiedPhone!,
        original,
      );
      if (!_current(revision)) return 'This session has ended.';
      _replace(item);
      return null;
    } catch (error) {
      if (_current(revision)) _failure(error);
      return _error ?? 'This session has ended.';
    } finally {
      if (_current(revision)) {
        _saving = false;
        _notify();
      }
    }
  }

  void _replace(VillagerListing item) {
    _listings.removeWhere((old) => old.listing.id == item.listing.id);
    _listings.insert(0, item);
    _updateDemoVisibility(item);
  }

  void _updateDemoVisibility(VillagerListing item) {
    if (!demoListings.any((demo) => demo.id == item.listing.id)) return;
    if (item.status == ListingApprovalStatus.approved) {
      _hiddenDemoIds.remove(item.listing.id);
    } else {
      _hiddenDemoIds.add(item.listing.id);
    }
  }

  void _failure(Object error) {
    _error = apiErrorMessage(error);
    if (error is DioException &&
        [401, 403].contains(error.response?.statusCode)) {
      final message = _error;
      _session.signOut();
      _error = message;
    }
  }

  String? reply(String id, String message) {
    if (!canManage) return 'Your enterprise profile must be approved first.';
    return _activities.replyTo(id, message, listingIds: _ownedIds);
  }

  bool _current(int revision) => !_disposed && revision == _revision;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    _session.removeListener(_sessionChanged);
    _activities.removeListener(_notify);
    super.dispose();
  }
}
