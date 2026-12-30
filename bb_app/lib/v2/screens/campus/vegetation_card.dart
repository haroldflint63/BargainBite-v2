import 'package:flutter/material.dart';

import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../map/map_layers.dart';

/// Plant life on campus, from one Sentinel-2 pass.
class VegetationCard extends StatelessWidget {
  const VegetationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: FutureBuilder(
        future: Vegetation.load(),
        builder: (context, snapshot) {
          final v = snapshot.data;
          final day = v == null
              ? ''
              : '${v.observed.month}/${v.observed.day}/${v.observed.year}';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Plant life on campus',
                  style: BBText.h3.copyWith(color: c.ink)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(BBTokens.r12),
                child: SizedBox(
                  height: 260,
                  width: double.infinity,
                  child: Image(
                    image: Vegetation.picture,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, 0.4),
                    semanticLabel: 'Map of plant life. Lawns and playing '
                        'fields are the greenest, roofs and parking lots the '
                        'least.',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Container(
                  width: 96,
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    gradient: const LinearGradient(colors: Vegetation.scale),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Less to more green',
                      style: BBText.caption.copyWith(color: c.muted)),
                ),
              ]),
              const SizedBox(height: 10),
              if (v != null) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const DataTag(DataKind.historical),
                    Text('Seen on $day',
                        style: BBText.caption.copyWith(color: c.muted)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                    'About ${(v.greenShare * 100).round()}% of this area has '
                    'dense plants, meaning a vegetation index (NDVI) of 0.4 or '
                    'more. It shows where it is green, not where there is '
                    'shade.',
                    style: BBText.caption.copyWith(color: c.muted)),
                const SizedBox(height: 4),
                Text('Contains modified Copernicus Sentinel data 2026.',
                    style: BBText.caption.copyWith(color: c.muted)),
              ],
            ],
          );
        },
      ),
    );
  }
}
