import 'package:flutter/widgets.dart';

/// Reads everything inside before what is beside it. Without this, a screen
/// reader goes line by line across cards and columns.
class ReadTogether extends StatelessWidget {
  const ReadTogether({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, explicitChildNodes: true, child: child);
}
