import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

const _walkingMetersPerMinute = 80;

Future<void> _openDirections(double lat, double lng) => launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
    );

IconData venueIcon(String kind) {
  final k = kind.toLowerCase();
  if (k.contains('coffee')) return Icons.local_cafe_rounded;
  if (k.contains('burger')) return Icons.lunch_dining_rounded;
  if (k.contains('sushi')) return Icons.set_meal_rounded;
  if (k.contains('chinese')) return Icons.rice_bowl_rounded;
  if (k.contains('mexican')) return Icons.local_fire_department_rounded;
  if (k.contains('sandwich')) return Icons.fastfood_rounded;
  if (k.contains('all-you')) return Icons.restaurant_rounded;
  if (k.contains('marketplace')) return Icons.storefront_rounded;
  return Icons.restaurant_menu_rounded;
}

/// Details for the selected venue pin.
class VenueCard extends StatelessWidget {
  const VenueCard({
    super.key,
    required this.venue,
    required this.center,
    required this.onClose,
  });

  final CsunVenue venue;
  final LatLng center;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final v = venue;
    final hour = DateTime.now().hour;
    final open = v.isOpenAt(hour);
    final meters =
        const Distance().as(LengthUnit.Meter, center, LatLng(v.lat, v.lng));
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: v.color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(venueIcon(v.kind), color: v.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.name,
                      style: BBText.h3.copyWith(color: c.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text('${v.kind} · ${v.location.label}',
                      style: BBText.caption.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
              onPressed: onClose,
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Badge(
                  open ? Icons.check_circle_rounded : Icons.schedule_rounded,
                  open ? 'Open · ${v.openHour}–${v.closeHour}' : 'Closed',
                  open ? BBTokens.successGreen : Colors.orange),
              if (v.acceptsDiningDollars)
                _Badge(Icons.credit_card_rounded, 'Matador \$',
                    const Color(0xFFE85D2C)),
              _Badge(Icons.timer_rounded, '${v.minutesToServe} min visit',
                  c.brand),
              _Badge(
                  Icons.directions_walk_rounded,
                  '${(meters / _walkingMetersPerMinute).ceil()} min walk from center',
                  c.muted),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: GradientButton(
                label: 'Get directions',
                icon: Icons.directions_rounded,
                onPressed: () => _openDirections(v.lat, v.lng),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Details for the selected deal pin.
class MapDealCard extends StatelessWidget {
  const MapDealCard({super.key, required this.deal, required this.onClose});

  final Deal deal;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final d = deal;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BBTokens.csunRed.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(d.emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.name,
                      style: BBText.h3.copyWith(color: c.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(d.store.name,
                      style: BBText.caption.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
              onPressed: onClose,
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _Badge(Icons.attach_money_rounded,
                '\$${d.price.toStringAsFixed(2)}', BBTokens.csunRed),
            _Badge(Icons.local_fire_department_rounded, '${d.calories} kcal',
                Colors.orange),
            _Badge(Icons.fitness_center_rounded, '${d.proteinGrams}g protein',
                c.brand),
            if (d.savingsPct != null)
              _Badge(Icons.trending_down_rounded,
                  '${d.savingsPct!.round()}% off', BBTokens.successGreen),
          ]),
          const SizedBox(height: 12),
          Text(d.aiReasoning,
              style: BBText.caption.copyWith(color: c.muted, height: 1.5),
              maxLines: 3,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Walk to ${d.store.name}',
            icon: Icons.directions_walk_rounded,
            onPressed: () => _openDirections(d.store.lat, d.store.lng),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.label, this.color);

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: BBText.caption.copyWith(
                color: color, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}
