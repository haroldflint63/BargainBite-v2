import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/bb_state.dart';
import '../../data/recipe.dart';
import '../../data/usage.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/video_frame.dart';

/// The recipe's video, with who made it and a link.
class RecipeVideo extends StatelessWidget {
  const RecipeVideo(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final title = recipe.videoTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(BBTokens.r16),
          child: AspectRatio(aspectRatio: 16 / 9, child: VideoPlayer(recipe)),
        ),
        const SizedBox(height: 8),
        Text(
          '${title == null ? 'By' : '“$title” by'} '
          '${recipe.videoCreator ?? 'its YouTube creator'}. It shows a similar '
          'dish, so follow the amounts and steps written here.',
          style: BBText.caption.copyWith(color: BBColors.of(context).muted),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => launchUrl(Uri.parse(recipe.videoUrl!)),
          icon: const Icon(Icons.open_in_new_rounded, size: 16),
          label: const Text('Open on YouTube'),
        ),
      ],
    );
  }
}

/// YouTube's player where the page can embed it, and a link elsewhere. Its own
/// controls have captions, speed, picture-in-picture and full screen.
class VideoPlayer extends StatefulWidget {
  const VideoPlayer(this.recipe, {super.key});

  final Recipe recipe;

  @override
  State<VideoPlayer> createState() => _VideoPlayerState();
}

class _VideoPlayerState extends State<VideoPlayer> {
  /// YouTube loads only when asked for.
  bool _playing = false;

  void _play() {
    context.read<BBAppState>().count(UsageCount.videos);
    if (canEmbedVideo) {
      setState(() => _playing = true);
    } else {
      launchUrl(Uri.parse(widget.recipe.videoUrl!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final title = recipe.videoTitle ?? '${recipe.name} video';
    if (_playing) return videoFrame(recipe.videoId!, title);
    return Semantics(
      button: true,
      label: 'Play the video: $title',
      child: Material(
        child: InkWell(onTap: _play, child: VideoPoster(recipe)),
      ),
    );
  }
}

/// A still from the recipe's video, with a play sign.
class VideoPoster extends StatelessWidget {
  const VideoPoster(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: BBTokens.matadorBlack),
          Image.network(
            recipe.videoThumbnailUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          const Center(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white,
              child:
                  Icon(Icons.play_arrow_rounded, size: 34, color: Colors.black),
            ),
          ),
        ]),
      );
}
