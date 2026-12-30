import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../campus/route_finder.dart';
import '../../campus/walk_planner.dart';
import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../planner/outdoor_advice.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/deal_card.dart';
import 'place_list.dart';

/// One place: the facts, how to walk there, and its deals.
class PlaceDetails extends StatelessWidget {
  const PlaceDetails({
    super.key,
    required this.venue,
    required this.from,
    required this.fromLabel,
    required this.routes,
    required this.choice,
    required this.onChoice,
    required this.time,
    required this.onTime,
    required this.onBack,
  });

  final CsunVenue venue;
  final LatLng from;
  final String fromLabel;

  /// Null while the campus map loads.
  final Map<RouteChoice, WalkingRoute?>? routes;
  final RouteChoice choice;
  final ValueChanged<RouteChoice> onChoice;

  /// When the student leaves. Null means now.
  final DateTime? time;
  final ValueChanged<DateTime?> onTime;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final deals =
        state.deals.where((d) => d.store.venueId == venue.id).toList();
    final menu =
        state.conditions.dining?.value[venue.name]?.menuUrl ?? venue.menuUrl;
    final facts = [
      'About \$${venue.avgPrice.toStringAsFixed(0)} for a meal (estimate)',
      'About ${venue.minutesToServe} minutes to order and eat (estimate)',
      if (venue.indoorSeating) 'Indoor seating nearby',
      if (venue.acceptsDiningDollars) 'Takes dining dollars',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          style:
              TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('All places'),
        ),
        Semantics(
          header: true,
          child: Text(venue.name, style: BBText.h2.copyWith(color: c.ink)),
        ),
        const SizedBox(height: 4),
        Text('${venue.kind}, ${venue.location.label}',
            style: BBText.body.copyWith(color: c.muted)),
        const SizedBox(height: 4),
        OpenLabel(venue),
        const SizedBox(height: 12),
        for (final fact in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(fact, style: BBText.body.copyWith(color: c.ink)),
          ),
        const SizedBox(height: 12),
        _walk(context, state, c),
        if (deals.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Deals here', style: BBText.h3.copyWith(color: c.ink)),
          const SizedBox(height: 8),
          for (final d in deals)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                onTap: () => DealSheet.show(context, d),
                child: Row(children: [
                  Expanded(
                      child: Text(d.name,
                          style: BBText.bodyStrong.copyWith(color: c.ink))),
                  Text('\$${d.price.toStringAsFixed(2)}',
                      style: BBText.bodyStrong.copyWith(color: c.ink)),
                ]),
              ),
            ),
        ],
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse(menu)),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('CSUN menu'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                launchUrl(Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'origin': '${from.latitude},${from.longitude}',
              'destination': '${venue.lat},${venue.lng}',
              'travelmode': 'walking',
            })),
            icon: const Icon(Icons.directions_walk_rounded, size: 18),
            label: const Text('Google Maps'),
          ),
        ]),
      ],
    );
  }

  Widget _walk(BuildContext context, BBAppState state, BBColors c) {
    final routes = this.routes;
    final leave = time ?? state.now();
    final minute = leave.hour * 60 + leave.minute;
    final advice = state.outdoorAt(leave.hour);
    final route = routes?[choice];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Walk from $fromLabel', style: BBText.h3.copyWith(color: c.ink)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final option in RouteChoice.values)
              ChoiceChip(
                label: Text(option.label),
                selected: option == choice,
                onSelected: (_) => onChoice(option),
              ),
          ]),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: routes == null
                ? Text('Loading the campus paths',
                    style: BBText.body.copyWith(color: c.muted))
                : route == null
                    ? Text('No mapped path avoids steps all the way.',
                        style: BBText.body.copyWith(color: c.ink))
                    : _summary(state, c, route, routes, leave),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Text(
                  time == null
                      ? 'Leaving now'
                      : 'Leaving at ${formatMinute(minute)}',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
            ),
            if (time != null)
              TextButton(
                  onPressed: () => onTime(null), child: const Text('Use now')),
          ]),
          Slider(
            value: minute.clamp(6 * 60, 21 * 60).toDouble(),
            min: 6 * 60,
            max: 21 * 60,
            divisions: 30,
            label: formatMinute(minute),
            semanticFormatterCallback: (v) =>
                'Leave at ${formatMinute(v.round())}',
            onChanged: (v) => onTime(DateTime(leave.year, leave.month,
                leave.day, v.round() ~/ 60, v.round() % 60)),
          ),
          if (state.forecast != null || advice.reasons.isNotEmpty)
            _advice(c, advice),
        ],
      ),
    );
  }

  Widget _summary(BBAppState state, BBColors c, WalkingRoute route,
      Map<RouteChoice, WalkingRoute?> routes, DateTime leave) {
    final fastest = routes[RouteChoice.fastest];
    final same = choice != RouteChoice.fastest &&
        fastest != null &&
        route.sameWayAs(fastest);
    final sunlight = WalkPlanner.sunlightAt(state, leave);
    final light = sunlight?.light;
    final notes = [
      if (same) 'This is the same way as the fastest route.',
      if (choice == RouteChoice.stepFree)
        'Uses no mapped steps. OpenStreetMap marks '
            '${(route.checked * 100).round()}% of it as wheelchair accessible '
            'and has no information on the rest, so check before relying on it.'
      else
        switch (route.steps) {
          0 => 'No mapped steps.',
          1 => 'Uses one stairway.',
          final n => 'Uses $n stairways.',
        },
      if (sunlight != null &&
          light != null &&
          route.shade != null &&
          light.direct + light.diffuse >= 20)
        'Sunlight ${(light.direct + light.diffuse).round()} W/m² '
            '(${sunlight.kind.label.toLowerCase()}, ${sunlight.source}).',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${route.wholeMinutes} min, ${(route.meters / 10).round() * 10} m',
          style: BBText.h2.copyWith(color: c.ink),
        ),
        const SizedBox(height: 2),
        Text(
          switch (route.shade) {
            null => 'The sun is down.',
            final share => 'About ${(share * 20).round() * 5}% in shade '
                '(estimate)',
          },
          style: BBText.bodyStrong.copyWith(color: c.ink),
        ),
        for (final note in notes)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(note, style: BBText.caption.copyWith(color: c.muted)),
          ),
      ],
    );
  }

  Widget _advice(BBColors c, OutdoorAdvice advice) {
    final color = switch (advice.level) {
      OutdoorLevel.good => c.good,
      OutdoorLevel.care => c.warn,
      OutdoorLevel.avoid => c.link,
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(
          advice.level == OutdoorLevel.good
              ? Icons.check_circle_outline_rounded
              : Icons.warning_amber_rounded,
          size: 18,
          color: color),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          [advice.level.label, ...advice.reasons].join('. '),
          style: BBText.caption.copyWith(color: c.ink),
        ),
      ),
    ]);
  }
}
