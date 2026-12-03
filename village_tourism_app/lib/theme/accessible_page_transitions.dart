import 'package:flutter/material.dart';

class AccessiblePageTransitions extends PageTransitionsBuilder {
  const AccessiblePageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return MediaQuery.disableAnimationsOf(context)
        ? child
        : const PageTransitionsTheme().buildTransitions(
            route,
            context,
            animation,
            secondaryAnimation,
            child,
          );
  }
}
