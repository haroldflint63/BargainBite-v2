import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/bb_theme.dart';

/// Opens another site in a new tab, and says so before it does.
class OutsideLink extends StatelessWidget {
  const OutsideLink(this.label, this.url,
      {super.key, this.icon, this.style, this.iconSize = 16});

  /// For credits, which should not compete with the page.
  factory OutsideLink.quiet(BuildContext context, String label, String url) =>
      OutsideLink(label, url,
          iconSize: 14,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: BBColors.of(context).muted,
            textStyle: BBText.caption,
          ));

  final String label;
  final String url;

  /// Turns the link into an outlined button that starts with this icon.
  final IconData? icon;
  final ButtonStyle? style;
  final double iconSize;

  void _open() => launchUrl(Uri.parse(url));

  @override
  Widget build(BuildContext context) {
    final text = Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: Text(label)),
      const SizedBox(width: 6),
      Icon(Icons.open_in_new_rounded,
          size: iconSize, semanticLabel: 'opens in a new tab'),
    ]);
    return switch (icon) {
      final icon? => OutlinedButton.icon(
          onPressed: _open, icon: Icon(icon, size: 18), label: text),
      null => TextButton(
          style: style ?? TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: _open,
          child: text),
    };
  }
}
