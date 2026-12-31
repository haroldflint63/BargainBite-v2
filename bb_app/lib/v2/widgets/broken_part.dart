import 'package:flutter/widgets.dart';

/// Stands in for a part of a page that failed to draw. In a release, Flutter
/// would leave an empty gray box there.
///
/// It uses no theme and no other widget of the app, because those may be what
/// failed.
class BrokenPart extends StatelessWidget {
  const BrokenPart({super.key});

  static Widget instead(FlutterErrorDetails _) => const BrokenPart();

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Color(0xFFFFF4E5),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'This part could not be shown. Load the page again, or open '
              'another page.',
              style: TextStyle(
                color: Color(0xFF18181B),
                fontFamily: 'Inter',
                fontSize: 16,
                height: 1.4,
              ),
            ),
          ),
        ),
      );
}
