import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'venue_icon.dart';

enum PlaceFilter {
  openNow('Open now'),
  deals('Has a deal'),
  indoor('Indoor seating'),
  close('5 min walk or less');

  const PlaceFilter(this.label);
  final String label;

  bool allows(CsunVenue v, BBAppState state) => switch (this) {
        openNow => state.openNow(v).open,
        deals => state.deals.any((d) => d.store.venueId == v.id),
        indoor => v.indoorSeating,
        close => v.walkFrom(state.home) <= 5,
      };
}

/// Open or closed, and whether CSUN says so or it is our planned hours.
class OpenLabel extends StatelessWidget {
  const OpenLabel(this.venue, {super.key});

  final CsunVenue venue;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final now = context.watch<BBAppState>().openNow(venue);
    return Text(
      '${now.open ? 'Open' : 'Closed'}${now.confirmed ? '' : ' (planned hours)'}',
      style: BBText.caption.copyWith(color: now.open ? c.good : c.muted),
    );
  }
}

class PlaceCard extends StatelessWidget {
  const PlaceCard(this.venue, {super.key, required this.onTap});

  final CsunVenue venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(children: [
        Icon(venueIcon(venue.kind), size: 22, color: c.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(venue.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: 2),
              OpenLabel(venue),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${venue.walkFrom(state.home)} min',
              style: BBText.bodyStrong.copyWith(color: c.ink)),
          const SizedBox(height: 2),
          Text('about \$${venue.avgPrice.toStringAsFixed(0)}',
              style: BBText.caption.copyWith(color: c.muted)),
        ]),
      ]),
    );
  }
}
