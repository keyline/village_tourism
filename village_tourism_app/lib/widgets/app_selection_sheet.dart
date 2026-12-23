import 'package:flutter/material.dart';

Future<T?> showAppSelectionSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool enableDrag = true,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  enableDrag: enableDrag,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  constraints: const BoxConstraints(maxWidth: 600),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
  ),
  builder: builder,
);

class AppSelectionSheet extends StatelessWidget {
  const AppSelectionSheet({
    required this.title,
    required this.sliver,
    this.searchField,
    this.footer,
    this.actions = const [],
    this.closeTooltip = 'Close selection',
    super.key,
  });

  final String title;
  final Widget sliver;
  final Widget? searchField;
  final Widget? footer;
  final List<Widget> actions;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          constraints: const BoxConstraints(minHeight: 48),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 48,
          ),
          prefixIconColor: theme.colorScheme.primary,
          suffixIconColor: theme.colorScheme.primary,
        ),
        listTileTheme: theme.listTileTheme.copyWith(
          dense: true,
          minTileHeight: 48,
          minLeadingWidth: 20,
          horizontalTitleGap: 10,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          iconColor: theme.colorScheme.primary,
          titleTextStyle: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          selectedTileColor: theme.colorScheme.primaryContainer,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardHeight),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  (MediaQuery.sizeOf(context).height - keyboardHeight) * .75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 6),
                    width: 28,
                    height: 3,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: .4),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Flexible(
                  child: CustomScrollView(
                    shrinkWrap: true,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  ...actions,
                                  IconButton(
                                    tooltip: closeTooltip,
                                    onPressed: () => Navigator.pop(context),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (searchField != null) ...[
                                const SizedBox(height: 4),
                                searchField!,
                                const SizedBox(height: 8),
                              ],
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        sliver: sliver,
                      ),
                    ],
                  ),
                ),
                if (footer != null) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: footer,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
