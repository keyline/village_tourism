import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';

import '../screens/villager_content/content_preview_media.dart';

class ListingDescription extends StatefulWidget {
  const ListingDescription({
    required this.text,
    this.html = '',
    this.maxHeight = 220,
    super.key,
  });
  final String text;
  final String html;
  final double maxHeight;

  @override
  State<ListingDescription> createState() => _ListingDescriptionState();
}

class _ListingDescriptionState extends State<ListingDescription> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(ListingDescription oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.text != widget.text || oldWidget.html != widget.html) &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: widget.maxHeight),
    child: Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scrollController,
        primary: false,
        padding: const EdgeInsets.only(right: 12),
        child: _content(context),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    if (widget.html.isEmpty) return Text(widget.text);
    return SelectionArea(
      child: HtmlWidget(
        widget.html,
        textStyle: Theme.of(context).textTheme.bodyMedium,
        customStylesBuilder: (element) =>
            [
              'p',
              'h2',
              'h3',
              'ul',
              'ol',
              'blockquote',
            ].contains(element.localName)
            ? {'margin-top': '0', 'margin-bottom': '8px'}
            : null,
        customWidgetBuilder: (element) =>
            [
              'img',
              'iframe',
              'video',
              'audio',
              'script',
              'style',
              'form',
              'svg',
            ].contains(element.localName)
            ? const SizedBox.shrink()
            : null,
        onTapUrl: (url) async {
          final uri = Uri.tryParse(url);
          if (uri == null || !['http', 'https'].contains(uri.scheme)) {
            return false;
          }
          await openContentLink(context, uri);
          return true;
        },
      ),
    );
  }
}
