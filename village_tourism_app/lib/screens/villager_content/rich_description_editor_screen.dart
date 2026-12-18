import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../theme/heritage_theme.dart';
import 'rich_description_controller.dart';

class RichDescriptionEditorScreen extends StatefulWidget {
  const RichDescriptionEditorScreen({
    required this.initialValue,
    required this.maxWords,
    required this.maxLength,
    required this.required,
    super.key,
  });
  final RichDescriptionValue initialValue;
  final int maxWords;
  final int maxLength;
  final bool required;

  @override
  State<RichDescriptionEditorScreen> createState() =>
      _RichDescriptionEditorScreenState();
}

class _RichDescriptionEditorScreenState
    extends State<RichDescriptionEditorScreen> {
  WebViewController? _webView;
  late RichDescriptionValue _value = widget.initialValue;
  String? _baseline;
  bool _ready = false;
  bool _failed = false;
  bool _committing = false;
  bool _leaving = false;
  Timer? _timeout;
  int _generation = 0;

  bool get _dirty => _baseline != null && _value.html != _baseline;
  String? get _validationError {
    if (_value.wordCount > widget.maxWords) {
      return 'Use at most ${widget.maxWords} words.';
    }
    if (_value.html.length > widget.maxLength) {
      return 'The formatted description is too long. Shorten the text or remove some formatting.';
    }
    if (widget.required && _value.wordCount == 0) {
      return 'Enter a long description.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () {
      if (mounted) setState(() => _failed = true);
    });
    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(Colors.white);
      await controller.addJavaScriptChannel(
        'EditorBridge',
        onMessageReceived: (message) {
          if (generation == _generation) {
            _onMessage(message);
          }
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            return uri?.scheme == 'file' &&
                    uri!.path.endsWith('/assets/description_editor/index.html')
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true &&
                mounted &&
                generation == _generation) {
              setState(() => _failed = true);
            }
          },
        ),
      );
      if (!mounted || generation != _generation) return;
      setState(() => _webView = controller);
      await controller.loadFlutterAsset('assets/description_editor/index.html');
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _onMessage(JavaScriptMessage message) async {
    if (!mounted) return;
    try {
      final data = jsonDecode(message.message);
      if (data is! Map<String, dynamic>) return;
      if (data['type'] == 'ready') {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        await _webView?.runJavaScript(
          'window.setDescription(${jsonEncode(_value.html)}, $scale);',
        );
        return;
      }
      if (data['type'] == 'error') {
        setState(() => _failed = true);
        return;
      }
      if (!['loaded', 'changed', 'commit'].contains(data['type'])) return;
      final value = RichDescriptionValue.fromMessage(data);
      if (value == null) return;
      setState(() {
        _value = value;
        if (data['type'] == 'loaded') {
          _timeout?.cancel();
          _baseline ??= value.html;
          _ready = true;
        }
      });
      if (data['type'] == 'commit' && _committing) {
        _timeout?.cancel();
        _committing = false;
        if (_validationError != null) {
          setState(() {});
          return;
        }
        setState(() => _leaving = true);
        Navigator.of(context).pop(value);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _committing = false;
        });
      }
    }
  }

  Future<void> _finish() async {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        setState(() {
          _committing = false;
          _failed = true;
        });
      }
    });
    setState(() => _committing = true);
    try {
      await _webView?.runJavaScript('window.finishDescription();');
    } catch (_) {
      if (mounted) {
        setState(() {
          _committing = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _leave() async {
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard description changes?'),
          content: const Text(
            'Your changes have not been added to the listing.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    if (mounted) {
      setState(() => _leaving = true);
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _leaving || !_dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        title: const Text(
          'Long description',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _leave,
          icon: const Icon(Icons.arrow_back),
        ),
        actions: heritageAppBarActions(
          context,
          actions: [
            TextButton(
              onPressed:
                  _ready && !_failed && !_committing && _validationError == null
                  ? _finish
                  : null,
              child: Text(_committing ? 'Saving?' : 'Done'),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _failed
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'The editor could not start. Your listing has not changed.',
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _failed = false;
                                  _ready = false;
                                });
                                _start();
                              },
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        if (_webView != null)
                          WebViewWidget(controller: _webView!),
                        if (!_ready)
                          const Center(child: CircularProgressIndicator()),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_value.wordCount} / ${widget.maxWords} words',
                    textAlign: TextAlign.end,
                  ),
                  if (_ready && _validationError != null)
                    Text(
                      _validationError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
