import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/youtube_video.dart';

class ContentVideoFields extends StatefulWidget {
  const ContentVideoFields({
    required this.urls,
    required this.onChanged,
    this.limit = 5,
    super.key,
  });
  final List<String> urls;
  final ValueChanged<List<String>> onChanged;
  final int limit;

  @override
  State<ContentVideoFields> createState() => _ContentVideoFieldsState();
}

class _ContentVideoFieldsState extends State<ContentVideoFields> {
  late final _controllers = widget.urls
      .map((url) => TextEditingController(text: url))
      .toList();

  void _changed() {
    widget.onChanged(
      _controllers.map((controller) => controller.text.trim()).toList(),
    );
    setState(() {});
  }

  Future<void> _open(String id) async {
    try {
      if (await launchUrl(
        YouTubeVideo.watch(id),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The platform may not have an application that can open this link.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open YouTube. Please try again.'),
        ),
      );
    }
  }

  void _remove(TextEditingController controller) {
    _controllers.remove(controller);
    _changed();
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'YouTube videos (optional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          Text(
            '${_controllers.length}/${widget.limit}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      const SizedBox(height: 2),
      Text(
        'Tap a preview to open YouTube.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      for (final (index, controller) in _controllers.indexed)
        Padding(
          key: ObjectKey(controller),
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: ValueKey('youtube-link-$index'),
                controller: controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                maxLength: 2048,
                style: Theme.of(context).textTheme.bodySmall,
                decoration: InputDecoration(
                  labelText: 'Video link ${index + 1}',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  counterText: '',
                  errorMaxLines: 3,
                  suffixIcon: YouTubeVideo.id(controller.text) == null
                      ? IconButton(
                          tooltip: 'Remove video ${index + 1}',
                          onPressed: () => _remove(controller),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        )
                      : null,
                ),
                validator: (value) {
                  if (YouTubeVideo.id(value ?? '') == null) {
                    return 'Enter a valid HTTPS YouTube video link or remove this row.';
                  }
                  if (_controllers
                          .where((other) => other.text.trim() == value?.trim())
                          .length >
                      1) {
                    return 'This link is already added.';
                  }
                  return null;
                },
                onChanged: (_) => _changed(),
              ),
              if (YouTubeVideo.id(controller.text) case final String id)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      key: ValueKey('youtube-preview-$index'),
                      height: 120,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Semantics(
                            label: 'Open video ${index + 1} on YouTube',
                            button: true,
                            child: Material(
                              color: const Color(0xffedf2e9),
                              child: InkWell(
                                key: ValueKey('open-youtube-$index'),
                                onTap: () => _open(id),
                                child: Image.network(
                                  YouTubeVideo.thumbnail(id),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.play_circle_outline,
                                      size: 32,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black87,
                                    ],
                                  ),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(10, 16, 10, 8),
                                  child: Text(
                                    'Open on YouTube \u2197',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: IconButton.filled(
                              tooltip: 'Remove video ${index + 1}',
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _remove(controller),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('add-youtube-link'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          ),
          onPressed: _controllers.length >= widget.limit
              ? null
              : () {
                  _controllers.add(TextEditingController());
                  _changed();
                },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add video link'),
        ),
      ),
    ],
  );

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }
}
