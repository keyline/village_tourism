import 'package:flutter_test/flutter_test.dart';
import 'package:setu/widgets/artwork_image.dart';

Finder artworkAsset(String asset) => find.byWidgetPredicate(
  (widget) => widget is ArtworkImage && widget.asset == asset,
);
