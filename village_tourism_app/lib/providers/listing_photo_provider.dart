import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/listing_photo.dart';
import 'villager_onboarding_provider.dart';

class ListingPhotoProvider extends ChangeNotifier {
  ListingPhotoProvider(this._session, {ImagePicker? picker, this.preferences})
    : _picker = picker ?? ImagePicker();

  final VillagerOnboardingProvider _session;
  final ImagePicker _picker;
  final SharedPreferences? preferences;
  static const _ownerKey = 'photo_picker_owner';
  List<String> _recovered = [];
  String? _recoveredOwner;
  String? recoveryError;
  bool _disposed = false;
  bool _picking = false;

  bool get hasRecovered =>
      _session.isApproved &&
      _recoveredOwner == _session.verifiedPhone &&
      (_recovered.isNotEmpty || recoveryError != null);
  bool get supportsCamera => _picker.supportsImageSource(ImageSource.camera);

  Future<void> recover() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _recoveredOwner = preferences?.getString(_ownerKey);
      final result = await _picker.retrieveLostData();
      if (_recoveredOwner == null || result.isEmpty) return;
      if (result.exception != null) throw result.exception!;
      _recovered = await _read(result.files ?? []);
    } catch (_) {
      recoveryError = 'Could not recover the photos. Please select them again.';
    } finally {
      await _clearPendingOwner();
      if (!_disposed) notifyListeners();
    }
  }

  List<String> takeRecovered() {
    if (!hasRecovered) return [];
    final result = _recovered;
    _recovered = [];
    recoveryError = null;
    return result;
  }

  Future<List<String>> pick(ImageSource source, int remaining) async {
    if (_picking || remaining <= 0 || !_session.isApproved) return [];
    final owner = _session.verifiedPhone;
    _picking = true;
    try {
      await preferences?.setString(_ownerKey, owner!);
      final files = source == ImageSource.gallery
          ? await _picker.pickMultiImage(
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 80,
              requestFullMetadata: false,
              limit: remaining,
            )
          : [
              ?await _picker.pickImage(
                source: source,
                maxWidth: 1600,
                maxHeight: 1600,
                imageQuality: 80,
                requestFullMetadata: false,
              ),
            ];
      final photos = await _read(files.take(remaining));
      return _session.isApproved && _session.verifiedPhone == owner
          ? photos
          : [];
    } on PlatformException catch (error) {
      throw PhotoSelectionException(
        error.code.contains('access') || error.code.contains('denied')
            ? 'Access was denied. Allow Camera or Photos in your device settings, then try again.'
            : 'Could not open the photo picker. Please try again.',
      );
    } on PhotoSelectionException {
      rethrow;
    } catch (_) {
      throw const PhotoSelectionException(
        'Could not read the photos. Please try another image.',
      );
    } finally {
      _picking = false;
      await _clearPendingOwner();
    }
  }

  Future<List<String>> _read(Iterable<XFile> files) async {
    final photos = <String>[];
    for (final file in files.take(10)) {
      if (await file.length() > ListingPhoto.maximumBytes) {
        throw const PhotoSelectionException(
          'Each photo must be 5 MB or smaller. Choose a smaller image.',
        );
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > ListingPhoto.maximumBytes) {
        throw const PhotoSelectionException(
          'Each photo must be 5 MB or smaller.',
        );
      }
      final mime = ListingPhoto.mimeType(bytes);
      if (mime == null) {
        throw const PhotoSelectionException('Choose a JPG, PNG or WebP photo.');
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          if (descriptor.width * descriptor.height > 20000000) {
            throw const PhotoSelectionException(
              'This photo is too large. Choose an image under 20 megapixels.',
            );
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
      photos.add(Uri.dataFromBytes(bytes, mimeType: mime).toString());
    }
    return photos.toSet().toList();
  }

  Future<void> _clearPendingOwner() async {
    try {
      await preferences?.remove(_ownerKey);
    } catch (_) {
      debugPrint('Could not clear the interrupted photo selection marker.');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class PhotoSelectionException implements Exception {
  const PhotoSelectionException(this.message);
  final String message;
}
