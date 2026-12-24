import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../theme/bb_theme.dart';

class RecipeSheet extends StatelessWidget {
  const RecipeSheet({super.key, required this.recipe});
  final Recipe recipe;
  String get _about => recipe.isEstimated ? '~' : '';

  static Future<void> show(BuildContext context, Recipe recipe) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RecipeSheet(recipe: recipe),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) {
        return Container(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Hero(
                    tag: 'recipe-${recipe.id}',
                    child: CachedNetworkImage(
                      imageUrl: recipe.imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: c.divider),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.name, style: BBText.h1.copyWith(color: c.ink)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _stat(c, Icons.schedule_rounded,
                          '$_about${recipe.minutes} min'),
                      _stat(c, Icons.attach_money_rounded,
                          '$_about\$${recipe.estimatedCost.toStringAsFixed(2)}'),
                      _stat(c, Icons.local_fire_department_rounded,
                          '$_about${recipe.calories} kcal'),
                      _stat(c, Icons.fitness_center_rounded,
                          '$_about${recipe.proteinGrams}g protein'),
                    ]),
                    if (recipe.dormFriendly) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: c.brand.withValues(alpha: 0.25)),
                        ),
                        child: Row(children: [
                          Icon(Icons.home_work_rounded,
                              size: 18, color: c.brand),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dorm friendly · only need ${recipe.gear.join(", ")}',
                              style: BBText.caption.copyWith(
                                  color: c.ink, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ]),
                      ),
                    ],
                    if (recipe.videoUrl != null) ...[
                      const SizedBox(height: 18),
                      Text('Watch tutorial',
                          style: BBText.h3.copyWith(color: c.ink)),
                      const SizedBox(height: 8),
                      _VideoTile(recipe: recipe),
                    ],
                    const SizedBox(height: 18),
                    Text('Search for more versions',
                        style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    _SourceLinks(recipe: recipe),
                    const SizedBox(height: 22),
                    Text('Ingredients',
                        style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    for (final i in recipe.ingredients)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: c.brand,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(i,
                                    style: BBText.body.copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    const SizedBox(height: 22),
                    Text('Steps', style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    for (var i = 0; i < recipe.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                margin: const EdgeInsets.only(top: 1),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.brand,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('${i + 1}',
                                    style: BBText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(recipe.steps[i],
                                    style: BBText.body.copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    if (recipe.tip != null) ...[
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: c.brand.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lightbulb_rounded,
                                  size: 18, color: c.brand),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(recipe.tip!,
                                    style: BBText.body.copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(BBColors c, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.divider),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: c.muted),
        const SizedBox(width: 6),
        Text(text,
            style: BBText.caption
                .copyWith(color: c.ink, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({required this.recipe});
  final Recipe recipe;

  Future<void> _open(BuildContext context) async {
    final url = recipe.videoUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.platformDefault);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open manually: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final thumb = recipe.videoThumbnailUrl;
    return GestureDetector(
      onTap: () => _open(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          color: c.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumb != null)
                      CachedNetworkImage(
                        imageUrl: thumb,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            Container(color: c.divider),
                      )
                    else
                      Container(color: c.divider),
                    Container(color: Colors.black.withValues(alpha: 0.25)),
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            size: 36, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Row(children: [
                  Icon(Icons.smart_display_rounded, size: 16, color: c.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      recipe.videoCreator ?? 'Watch on YouTube',
                      style: BBText.caption
                          .copyWith(color: c.ink, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Icon(Icons.open_in_new_rounded, size: 14, color: c.muted),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceLinks extends StatelessWidget {
  const _SourceLinks({required this.recipe});
  final Recipe recipe;

  Future<void> _open(BuildContext context, String url) async {
    final ok =
        await launchUrl(Uri.parse(url), mode: LaunchMode.platformDefault);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final q = Uri.encodeComponent(recipe.name);
    final sources = <_Src>[
      _Src('Allrecipes', 'https://www.allrecipes.com/search?q=$q',
          const Color(0xFFE3242B)),
      _Src('YouTube', 'https://www.youtube.com/results?search_query=$q+recipe',
          const Color(0xFFCC0000)),
      _Src('Google', 'https://www.google.com/search?q=$q+recipe',
          const Color(0xFF4285F4)),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in sources)
          GestureDetector(
            onTap: () => _open(context, s.url),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: s.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: s.color.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration:
                      BoxDecoration(color: s.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(s.label,
                    style: BBText.caption
                        .copyWith(color: c.ink, fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                Icon(Icons.open_in_new_rounded, size: 12, color: c.muted),
              ]),
            ),
          ),
      ],
    );
  }
}

class _Src {
  const _Src(this.label, this.url, this.color);
  final String label;
  final String url;
  final Color color;
}
