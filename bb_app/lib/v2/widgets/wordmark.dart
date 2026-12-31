import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';

/// The name of the app, with its mark.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ExcludeSemantics(
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BBTokens.csunRed,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text('B', style: BBText.h3.copyWith(color: Colors.white)),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
          child: Text('BargainByte', style: BBText.h3.copyWith(color: c.ink))),
    ]);
  }
}
