import 'package:flutter/widgets.dart';

const canEmbedVideo = false;

/// Never shown: callers check [canEmbedVideo] and open a link instead.
Widget videoFrame(String videoId, String title) => const SizedBox.shrink();
