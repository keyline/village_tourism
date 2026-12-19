import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

import '../../providers/connection_provider.dart';
import '../../theme/app_theme.dart';

class NoInternetScreen extends StatelessWidget {
  const NoInternetScreen({
    required this.issue,
    required this.onRetry,
    this.isChecking = false,
    this.retryFailed = false,
    super.key,
  });

  final ConnectionIssue issue;
  final VoidCallback onRetry;
  final bool isChecking;
  final bool retryFailed;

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
                              Icons.wifi_off_rounded,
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
                          child: Text(
                            issue == ConnectionIssue.offline
                                ? 'No internet connection'
                                : 'Unable to connect',
                            style: text.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          issue == ConnectionIssue.offline
                              ? 'Connect to Wi-Fi or mobile data, then try again.'
                              : 'We cannot reach SETU right now. Check your connection and try again.',
                          style: text.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: isChecking ? null : onRetry,
                          icon: isChecking
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            isChecking ? 'Checking connection...' : 'Retry',
                          ),
                        ),
                        if (retryFailed) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              'Still unable to connect. Please try again in a moment.',
                              style: text.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Your current page is kept open.',
                          style: text.bodySmall,
                          textAlign: TextAlign.center,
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
