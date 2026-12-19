import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/listing_photo.dart';
import '../service/listing_photo_processor.dart';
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
              requestFullMetadata: false,
              limit: remaining,
            )
          : [
              ?await _picker.pickImage(
                source: source,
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
    } on FormatException catch (error) {
      throw PhotoSelectionException(error.message);
    } catch (_) {
      throw const PhotoSelectionException(
        'Could not prepare the photos. Please try another image.',
      );
    } finally {
      _picking = false;
      await _clearPendingOwner();
    }
  }

  Future<List<String>> _read(Iterable<XFile> files) async {
    final photos = <String>[];
    for (final file in files.take(10)) {
      if (await file.length() > ListingPhoto.maximumInputBytes) {
        throw const PhotoSelectionException(
          'Each photo must be 40 MB or smaller.',
        );
      }
      final bytes = await ListingPhotoProcessor.prepare(
        await file.readAsBytes(),
      );
      photos.add(Uri.dataFromBytes(bytes, mimeType: 'image/jpeg').toString());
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
