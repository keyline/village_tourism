import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/listing_coordinates.dart';
import '../../providers/villager_content_provider.dart';

class ListingMapPicker extends StatefulWidget {
  const ListingMapPicker({required this.area, this.initial, super.key});
  final Map<String, dynamic> area;
  final ListingCoordinates? initial;

  @override
  State<ListingMapPicker> createState() => _ListingMapPickerState();
}

class _ListingMapPickerState extends State<ListingMapPicker> {
  ListingCoordinates? _center;
  ListingCoordinates? _selected;
  Uint8List? _image;
  int _zoom = 15;
  int _imageHeight = 240;
  Size _viewport = Size.zero;
  Offset _gestureStart = Offset.zero;
  Offset _drag = Offset.zero;
  double _scale = 1;
  String? _error;
  String? _notice;
  bool _loading = true;
  bool _moving = false;
  bool _pinching = false;
  int _request = 0;

  bool get _ready => _image != null && !_loading && _error == null;

  double get _imageScale =>
      math.min(_viewport.width / 360, _viewport.height / _imageHeight);

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    _load();
  }

  Future<void> _load() async {
    if (_center != null) {
      await _fetch(_center!, _zoom);
      return;
    }
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final initial = widget.initial;
      final area = await (initial == null
          ? context.read<VillagerContentProvider>().mapCenter(widget.area)
          : Future.value(ListingMapCenter(point: initial, zoom: 16)));
      if (!mounted || request != _request) return;
      _notice = area.message;
      await _fetch(area.point, area.zoom);
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _error = 'The map is unavailable. Try again or enter coordinates in the form.';
        });
      }
    }
  }

  Future<void> _fetch(
    ListingCoordinates point,
    int zoom, {
    bool select = false,
  }) async {
    final request = ++_request;
    final height = _viewport.width > 0
        ? (_viewport.height * 360 / _viewport.width).round().clamp(120, 600)
        : 600;
    setState(() {
      _loading = true;
      _error = null;
      _moving = false;
    });
    try {
      final image = await context.read<VillagerContentProvider>().locationMap(
        point,
        zoom,
        height: height,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _image = image;
        _imageHeight = height;
        _center = point;
        _zoom = zoom;
        if (select) {
          _selected = point;
          _notice = null;
        }
        _drag = Offset.zero;
        _scale = 1;
        _loading = false;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _drag = Offset.zero;
          _scale = 1;
          _error = 'The map could not be updated. Try again or enter coordinates in the form.';
        });
      }
    }
  }

  void _start(ScaleStartDetails details) {
    if (!_ready) return;
    setState(() {
      _pinching = details.pointerCount > 1;
      _moving = true;
      _gestureStart = details.localFocalPoint;
    });
  }

  void _move(ScaleUpdateDetails details) {
    if (!_ready) return;
    setState(() {
      _pinching = _pinching || details.pointerCount > 1;
      _drag = details.localFocalPoint - _gestureStart;
      _scale = details.scale.clamp(.25, 4);
    });
  }

  void _end(ScaleEndDetails details) {
    if (!_ready || !_moving) return;
    final moved = _drag.distance > 1;
    final zoom = (_zoom + (math.log(_scale) / math.ln2).round()).clamp(5, 19);
    if (!moved && zoom == _zoom) {
      setState(() {
        _moving = false;
        _drag = Offset.zero;
        _scale = 1;
      });
      return;
    }
    final point = _center!.offsetPixels(
      -_drag.dx / (_imageScale * _scale),
      -_drag.dy / (_imageScale * _scale),
      _zoom,
    );
    _fetch(point, zoom, select: moved && (!_pinching || _selected != null));
  }

  void _tap(TapUpDetails details) {
    if (!_ready) return;
    final offset = details.localPosition - _viewport.center(Offset.zero);
    if (offset.dx.abs() > 360 * _imageScale / 2 ||
        offset.dy.abs() > _imageHeight * _imageScale / 2) {
      return;
    }
    final point = _center!.offsetPixels(
      offset.dx / _imageScale,
      offset.dy / _imageScale,
      _zoom,
    );
    _fetch(point, _zoom, select: true);
  }

  Widget _errorMessage() => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_image == null) ...[
            const Icon(Icons.map_outlined, size: 40),
            const SizedBox(height: 12),
          ],
          Text(_error!, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Try map again'),
          ),
        ],
      ),
    ),
  );

  Widget _map() => LayoutBuilder(
    builder: (context, constraints) {
      _viewport = constraints.biggest;
      if (_image == null) {
        return Center(
          child: _error != null
              ? _errorMessage()
              : const CircularProgressIndicator(),
        );
      }
      final request = _request;
      final displayedImage = _image!;
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              key: const Key('listing-location-map'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: _ready ? _tap : null,
              onDoubleTap: _ready && _zoom < 19
                  ? () => _fetch(_center!, _zoom + 1)
                  : null,
              onScaleStart: _ready ? _start : null,
              onScaleUpdate: _ready ? _move : null,
              onScaleEnd: _ready ? _end : null,
              child: Center(
                child: Transform.translate(
                  offset: _drag,
                  child: Transform.scale(
                    scale: _scale,
                    child: Image.memory(
                      displayedImage,
                      key: ObjectKey(displayedImage),
                      width: 360 * _imageScale,
                      height: _imageHeight * _imageScale,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stack) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted &&
                              request == _request &&
                              identical(displayedImage, _image) &&
                              !_loading &&
                              _error == null) {
                            setState(
                              () => _error = 'The map image is unavailable. Try again or enter coordinates in the form.',
                            );
                          }
                        });
                        return const Center(
                          child: Icon(Icons.map_outlined, size: 40),
                        );
                      },
                      semanticLabel: 'Map: drag to move, pinch or double tap to zoom, or tap to place the pin.',
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: IgnorePointer(
                child: Transform.translate(
                  offset: const Offset(0, -20),
                  child: Icon(
                    Icons.location_on,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
            if (_loading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(),
              ),
            if (_error != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: _errorMessage(),
                ),
              ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 28,
            height: 3,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Choose listing location',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Close map',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            'Move the map to place the pin. Pinch to zoom.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: _map(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _moving
                    ? 'Release the map to choose this point.'
                    : _selected == null
                    ? (_notice ??
                          'Move the map or tap the exact place to choose a location.')
                    : 'Check the pin, then confirm this location.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('confirm-listing-location'),
                onPressed: !_ready || _moving || _selected == null
                    ? null
                    : () => Navigator.pop(context, _selected),
                icon: const Icon(Icons.check),
                label: const Text('Confirm this location'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
