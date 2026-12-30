import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

const canEmbedVideo = true;

/// YouTube's own player, from the domain that sets no cookies until play.
Widget videoFrame(String videoId, String title) => HtmlElementView.fromTagName(
      key: ValueKey(videoId),
      tagName: 'iframe',
      onElementCreated: (element) {
        (element as web.HTMLIFrameElement)
          ..src = 'https://www.youtube-nocookie.com/embed/$videoId'
              '?autoplay=1&playsinline=1&rel=0'
          ..title = title
          ..allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen'
          ..referrerPolicy = 'strict-origin-when-cross-origin'
          ..style.border = '0'
          ..style.width = '100%'
          ..style.height = '100%';
      },
    );
