import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/campus_time.dart';
import '../data/csun_data.dart';
import '../satellite/imaging_passes.dart';
import '../satellite/orbit.dart';
import '../services/open_data.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'lab/connection_check.dart';
import 'lab/world_map.dart';

/// Where the satellites behind the plant-life map are, and when their cameras
/// can next see campus. An engineering extra, apart from the dining app.
class SatelliteLabScreen extends StatefulWidget {
  const SatelliteLabScreen(
      {super.key, this.orbits, this.countOverhead, this.measure});

  /// These replace the network in tests.
  final Stream<Map<ImagingSatellite, Orbit>>? orbits;
  final Future<Overhead?> Function()? countOverhead;
  final Future<int?> Function()? measure;

  @override
  State<SatelliteLabScreen> createState() => _SatelliteLabScreenState();
}

class _SatelliteLabScreenState extends State<SatelliteLabScreen> {
  Map<ImagingSatellite, Orbit>? _orbits;
  List<ImagingPass> _passes = const [];
  ImagingSatellite _selected = ImagingSatellite.all.first;
  Timer? _clock;
  late final StreamSubscription<Map<ImagingSatellite, Orbit>> _loading;

  /// Drag and small engine burns make older orbits unreliable.
  static const _longestPrediction = Duration(days: 14);

  @override
  void initState() {
    super.initState();
    _loading =
        (widget.orbits ?? loadOrbits(context.read<OpenData>())).listen(_show);
    _clock =
        Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock?.cancel();
    _loading.cancel();
    super.dispose();
  }

  void _show(Map<ImagingSatellite, Orbit> orbits) => setState(() {
        _orbits = orbits;
        _passes = imagingPasses({
          for (final MapEntry(:key, :value) in orbits.entries)
            if (_age(value) <= _longestPrediction) key: value,
        }, DateTime.now().toUtc());
      });

  static Duration _age(Orbit orbit) =>
      DateTime.now().toUtc().difference(orbit.epoch);

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final orbits = _orbits;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: PageList(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
          children: [
            const PageHeader(
              'Satellite lab',
              'The campus plant-life map comes from public camera satellites. '
                  'See where they are, and when they can next see CSUN.',
            ),
            if (orbits == null)
              const SkeletonBox(height: 320)
            else ...[
              _positions(c, orbits),
              const SizedBox(height: 32),
              _nextPasses(c),
            ],
            const SizedBox(height: 32),
            _delay(c),
            const SizedBox(height: 32),
            const Heading('Overhead is not the same as online'),
            const SizedBox(height: 4),
            Text(
              'Counts the satellites of one internet network that are above '
              'campus now, and measures your own connection.',
              style: BBText.body.copyWith(color: c.ink),
            ),
            const SizedBox(height: 12),
            ConnectionCheck(
                countOverhead: widget.countOverhead, measure: widget.measure),
          ],
        ),
      ),
    );
  }

  Widget _positions(BBColors c, Map<ImagingSatellite, Orbit> orbits) {
    final now = DateTime.now().toUtc();
    final orbit = orbits[_selected]!;
    final here = orbit.over(now);
    final age = _age(orbit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('Where they are now'),
        const SizedBox(height: 12),
        FilterRow(children: [
          for (final satellite in orbits.keys)
            ChoiceChip(
              label: Text(satellite.label),
              selected: satellite == _selected,
              onSelected: (_) => setState(() => _selected = satellite),
            ),
        ]),
        const SizedBox(height: 12),
        Semantics(
          label: here == null
              ? 'World map'
              : 'World map. ${_selected.label} is over ${_place(here)}.',
          child: WorldMap(orbits: orbits, selected: _selected, time: now),
        ),
        const SizedBox(height: 10),
        if (here != null)
          Text(
            '${_selected.label} is ${here.heightKm.round()} km up, over '
            '${_place(here)}. The line is its path for the next '
            '${WorldMap.trackMinutes} minutes, about as wide as its picture.',
            style: BBText.body.copyWith(color: c.ink),
          ),
        const SizedBox(height: 4),
        Text(
          'Predicted with SGP4 from an orbit measured '
          '${age.inHours < 48 ? '${age.inHours} hours' : '${age.inDays} days'} '
          'ago. Orbits from CelesTrak. '
          'Picture: NASA Blue Marble.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
      ],
    );
  }

  static String _place(GroundPoint p) =>
      '${p.latitude.abs().toStringAsFixed(1)}° '
      '${p.latitude >= 0 ? 'north' : 'south'}, '
      '${p.longitude.abs().toStringAsFixed(1)}° '
      '${p.longitude >= 0 ? 'east' : 'west'}';

  Widget _nextPasses(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading('When a camera can next see campus'),
          const SizedBox(height: 4),
          Text(
            'Daylight passes in the next 10 days. Clouds can still hide the '
            'ground, and the operator decides when the camera is on.',
            style: BBText.body.copyWith(color: c.ink),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(children: [
              if (_passes.isEmpty)
                Text(
                    'CelesTrak did not answer, and the saved orbits are too '
                    'old to predict a pass.',
                    style: BBText.body.copyWith(color: c.ink)),
              for (final pass in _passes)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: MergeSemantics(
                    // Large text puts the distance below.
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(formatMoment(utcToCampus(pass.time)),
                                style:
                                    BBText.bodyStrong.copyWith(color: c.ink)),
                            Text(pass.satellite.label,
                                style: BBText.caption.copyWith(color: c.muted)),
                          ],
                        ),
                        Text('${pass.offsetKm.round()} km from campus',
                            style: BBText.body.copyWith(color: c.ink)),
                      ],
                    ),
                  ),
                ),
            ]),
          ),
        ],
      );

  /// The least time for a signal to go up to a satellite, down to the ground,
  /// and back the same way. Real networks add more.
  static double _roundTripMs(double heightKm, double elevation) {
    const earth = 6371.0;
    const light = 299.792458;
    final e = elevation * pi / 180;
    final slant = sqrt(pow(earth + heightKm, 2) - pow(earth * cos(e), 2)) -
        earth * sin(e);
    return 4 * slant / light;
  }

  Widget _delay(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading('Why height matters for satellite internet'),
          const SizedBox(height: 4),
          Text(
            'The shortest possible round trip through one satellite that is 45° '
            'above the horizon, worked out from the speed of light. Real '
            'networks take longer. BargainByte does not use a satellite '
            'connection.',
            style: BBText.body.copyWith(color: c.ink),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(children: [
              for (final (label, height) in const [
                ('Low orbit, 550 km', 550.0),
                ('Low orbit, 630 km', 630.0),
                ('Medium orbit, 8,000 km', 8000.0),
                ('Geostationary, 35,786 km', 35786.0),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: MergeSemantics(
                    child: Row(children: [
                      Expanded(
                          child: Text(label,
                              style: BBText.body.copyWith(color: c.ink))),
                      Text('${_roundTripMs(height, 45).round()} ms',
                          style: BBText.bodyStrong.copyWith(color: c.ink)),
                    ]),
                  ),
                ),
            ]),
          ),
        ],
      );
}
