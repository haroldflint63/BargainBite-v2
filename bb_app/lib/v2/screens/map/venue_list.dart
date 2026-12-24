import 'package:flutter/material.dart';

import '../../data/csun_data.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'map_cards.dart';

/// The venues on the map as a list: a column beside it on wide screens, a
/// scrolling row along the bottom on phones.
class VenueList extends StatelessWidget {
  const VenueList({
    super.key,
    required this.venues,
    required this.selectedId,
    required this.onSelect,
    required this.axis,
  });

  final List<CsunVenue> venues;
  final String? selectedId;
  final ValueChanged<CsunVenue> onSelect;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final sorted = [...venues]..sort((a, b) {
        if (a.isOpenAt(hour) != b.isOpenAt(hour)) {
          return a.isOpenAt(hour) ? -1 : 1;
        }
        return a.name.compareTo(b.name);
      });
    final horizontal = axis == Axis.horizontal;
    return ListView.separated(
      scrollDirection: axis,
      padding: horizontal
          ? const EdgeInsets.symmetric(horizontal: 12)
          : const EdgeInsets.all(12),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8, height: 8),
      itemBuilder: (context, i) => SizedBox(
        width: horizontal ? 230 : null,
        child: _tile(context, sorted[i], sorted[i].isOpenAt(hour)),
      ),
    );
  }

  Widget _tile(BuildContext context, CsunVenue venue, bool open) {
    final c = BBColors.of(context);
    return Semantics(
      button: true,
      selected: venue.id == selectedId,
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        radius: BBTokens.r16,
        borderColor: venue.id == selectedId ? c.brand : null,
        onTap: () => onSelect(venue),
        child: Row(children: [
          Icon(venueIcon(venue.kind), size: 20, color: c.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(venue.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BBText.bodyStrong.copyWith(color: c.ink)),
                Text(
                  open
                      ? 'Open until ${formatHour(venue.closeHour)}'
                      : 'Opens at ${formatHour(venue.openHour)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BBText.caption
                      .copyWith(color: open ? BBTokens.openGreen : c.muted),
                ),
              ],
            ),
          ),
          Text('~\$${venue.avgPrice.toStringAsFixed(0)}',
              style: BBText.bodyStrong.copyWith(color: c.ink)),
        ]),
      ),
    );
  }
}
