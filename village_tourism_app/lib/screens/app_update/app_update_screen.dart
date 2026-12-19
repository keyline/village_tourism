import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

import '../../theme/app_theme.dart';

class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({
    required this.installedVersion,
    required this.minimumVersion,
    required this.onUpdate,
    required this.onCheck,
    this.isChecking = false,
    this.checkFailed = false,
    super.key,
  });

  final String installedVersion;
  final String minimumVersion;
  final Future<bool> Function() onUpdate;
  final VoidCallback onCheck;
  final bool isChecking;
  final bool checkFailed;

  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends State<AppUpdateScreen> {
  bool _openingStore = false;
  bool _storeFailed = false;

  Future<void> _openStore() async {
    setState(() {
      _openingStore = true;
      _storeFailed = false;
    });
    var opened = false;
    try {
      opened = await widget.onUpdate();
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    setState(() {
      _openingStore = false;
      _storeFailed = !opened;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return HeritageScaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            child: Icon(
                              Icons.system_update_rounded,
                              size: 48,
                              color: AppColors.forTheme(
                                context,
                                JharkhandColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Semantics(
                          liveRegion: true,
                          header: true,
                          child: Text(
                            'Update SETU to continue',
                            style: text.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'A newer version is required to keep using SETU. '
                          'Please update the app from the store.',
                          style: text.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Your version: ${widget.installedVersion}\n'
                          'Minimum required: ${widget.minimumVersion}',
                          style: text.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _openingStore ? null : _openStore,
                          icon: _openingStore
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.open_in_new_rounded, size: 18),
                          label: Text(
                            _openingStore ? 'Opening store...' : 'Update now',
                          ),
                        ),
                        if (_storeFailed) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Unable to open the store. Check your connection '
                              'and try Update now again.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: widget.isChecking ? null : widget.onCheck,
                          child: Text(
                            widget.isChecking ? 'Checking...' : 'Check again',
                          ),
                        ),
                        if (widget.checkFailed)
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Unable to check for updates right now. '
                              'The required update still applies.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
