import 'package:flutter/material.dart';

class ListingSortButton extends StatelessWidget {
  const ListingSortButton({
    required this.nearestFirst,
    required this.onToggleSort,
    super.key,
  });

  final bool nearestFirst;
  final VoidCallback onToggleSort;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
          alignment: Alignment.centerLeft,
        ),
        onPressed: onToggleSort,
        icon: Icon(
          nearestFirst ? Icons.near_me : Icons.swap_vert_rounded,
          size: 15,
        ),
        label: Text(nearestFirst ? 'Nearest first' : 'Local favourites'),
      ),
    );
  }
}
