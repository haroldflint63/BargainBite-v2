import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/conditions.dart';
import '../../data/csun_data.dart';
import '../../planner/outdoor_advice.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/line_chart.dart';
import '../../widgets/outside_link.dart';
import '../../widgets/read_together.dart';
import '../../widgets/responsive_grid.dart';
import 'about_data.dart';
import 'satellite_view.dart';
import 'vegetation_card.dart';

/// Weather, alerts and satellite data for campus, each with its source and age.
class CampusScreen extends StatefulWidget {
  const CampusScreen({super.key});

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  bool _loading = false;

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await context.read<BBAppState>().refreshForecast();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final wide = BBBreakpoints.isWide(context);
    final sunlight = _card(_sunlight(state, c));
    final walking = _card(_walking(state, c));
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: PageList(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
          children: [
            PageHeader(
              'Campus Intelligence',
              'Weather and satellite data for the CSUN campus.',
              trailing: IconButton(
                tooltip: 'Refresh',
                onPressed: _loading ? null : _refresh,
                icon: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh_rounded),
              ),
            ),
            ..._alerts(state, c),
            ..._now(state, c),
            const SizedBox(height: 24),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(flex: 3, child: ReadTogether(child: sunlight)),
                  Expanded(flex: 2, child: ReadTogether(child: walking)),
                ],
              )
            else ...[
              sunlight,
              const SizedBox(height: 16),
              walking,
            ],
            const SizedBox(height: 16),
            if (wide)
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(
                      flex: 3, child: ReadTogether(child: SatelliteView())),
                  Expanded(
                      flex: 2, child: ReadTogether(child: VegetationCard())),
                ],
              )
            else ...const [
              SatelliteView(),
              SizedBox(height: 16),
              VegetationCard(),
            ],
            const SizedBox(height: 32),
            const HowDataHelps(),
            const SizedBox(height: 32),
            const AboutData(),
          ],
        ),
      ),
    );
  }

  static Widget _card(Widget child) =>
      GlassCard(padding: const EdgeInsets.all(20), child: child);

  // ---- Alerts ----

  List<Widget> _alerts(BBAppState state, BBColors c) {
    final alerts = state.alerts;
    if (alerts == null) {
      return [
        if (!_loading)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
                'Weather alerts could not be read. Check weather.gov for '
                'official alerts.',
                style: BBText.body.copyWith(color: c.muted)),
          ),
      ];
    }
    return [
      if (alerts.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
              'No National Weather Service alerts for campus, checked at '
              '${_clock(state.conditions.alerts!.fetchedAt)}.',
              style: BBText.body.copyWith(color: c.muted)),
        ),
      for (final alert in alerts)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _AlertCard(alert),
        ),
    ];
  }

  // ---- Now ----

  List<Widget> _now(BBAppState state, BBColors c) {
    final f = state.forecast;
    if (f == null) {
      return [
        GlassCard(
          child: Text(
              _loading
                  ? 'Reading the forecast'
                  : 'The forecast is not available. Suggestions ignore the '
                      'weather until it loads.',
              style: BBText.body.copyWith(color: c.ink)),
        ),
      ];
    }
    final air = state.conditions.air;
    final advice = state.outdoorAt(state.now().hour);
    final tiles = <(String, String, String?)>[
      (
        'Temperature',
        '${f.temperature}°F',
        f.feelsLike == null ? null : 'Feels like ${f.feelsLike}°F'
      ),
      if (f.humidity case final v?) ('Humidity', '$v%', null),
      if (f.wind case final v?)
        ('Wind', '$v mph', f.gusts == null ? null : 'Gusts to ${f.gusts} mph'),
      if (f.uv case final v?)
        (
          'UV index',
          '${v.round()}',
          switch (v.round()) {
            <= 2 => 'Low',
            <= 5 => 'Moderate',
            <= 7 => 'High',
            <= 10 => 'Very high',
            _ => 'Extreme',
          }
        ),
      if (f.cloudCover case final v?) ('Cloud cover', '$v%', f.condition),
      if (f.visibilityMiles case final v?)
        ('Visibility', '${v.round()} mi', null),
      if (air case final reading?)
        ('Air quality index', '${reading.value.index}', reading.value.label),
    ];
    return [
      Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Heading(advice.level.label),
          const DataTag(DataKind.forecast),
          if (state.forecastAt case final at?)
            Text('Updated at ${_clock(at)}',
                style: BBText.caption.copyWith(color: c.muted)),
        ],
      ),
      if (advice.reasons.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text('${advice.reasons.join('. ')}.',
            style: BBText.body.copyWith(color: c.muted)),
      ],
      const SizedBox(height: 16),
      ResponsiveGrid(minColumnWidth: 140, gap: 12, children: [
        for (final (label, value, note) in tiles)
          GlassCard(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 74),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: BBText.caption.copyWith(color: c.muted)),
                  const SizedBox(height: 4),
                  Text(value, style: BBText.h2.copyWith(color: c.ink)),
                  if (note != null)
                    Text(note, style: BBText.caption.copyWith(color: c.muted)),
                ],
              ),
            ),
          ),
      ]),
    ];
  }

  // ---- Sunlight ----

  Widget _sunlight(BBAppState state, BBColors c) {
    final reading = state.conditions.sunlight;
    final today = state.now();
    Map<int, double> on(DateTime day) => {
          for (final h in reading?.value ?? const <SolarHour>[])
            if (h.time.day == day.day) h.time.hour: h.total,
        };
    final seen = on(today);
    final yesterday = on(DateTime(today.year, today.month, today.day)
        .subtract(const Duration(hours: 12)));
    final expected = {
      for (final h in state.forecast?.hours ?? const [])
        if (h.sunlight != null) h.hour as int: h.sunlight as double,
    };
    if (seen.isEmpty && expected.isEmpty) {
      return Text('Sunlight data is not available right now.',
          style: BBText.body.copyWith(color: c.ink));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LineChart(
          title: 'Sunlight on campus today',
          unit: 'W/m²',
          formatHour: formatHour,
          lines: [
            if (seen.isNotEmpty)
              ChartLine(
                  label: 'Seen by satellite', color: c.satellite, points: seen),
            if (expected.isNotEmpty)
              ChartLine(
                  label: 'Forecast',
                  color: c.warn,
                  points: expected,
                  dashed: true),
            if (yesterday.isNotEmpty)
              ChartLine(label: 'Yesterday', color: c.muted, points: yesterday),
          ],
        ),
        const SizedBox(height: 12),
        if (reading != null)
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DataTag(reading.kind),
              Text(
                'Latest hour ${formatHour(reading.validAt?.hour ?? 0)}. '
                '${reading.source}.',
                style: BBText.caption.copyWith(color: c.muted),
              ),
            ],
          )
        else
          Text(
              'Satellite readings are not available, so this is the forecast '
              'only.',
              style: BBText.caption.copyWith(color: c.muted)),
        const SizedBox(height: 6),
        Text(
            'Each point is the average for the hour before it, on level ground '
            'with no shade.',
            style: BBText.caption.copyWith(color: c.muted)),
      ],
    );
  }

  // ---- Walking ----

  Widget _walking(BBAppState state, BBColors c) {
    final now = state.now().hour;
    final hours = [
      for (final h in state.forecast?.hours ?? const [])
        if (h.hour as int >= now && (h.hour as int) <= 21) h,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('Walking conditions', style: BBText.h3),
        const SizedBox(height: 4),
        Text('For the rest of today.',
            style: BBText.caption.copyWith(color: c.muted)),
        const SizedBox(height: 8),
        if (hours.isEmpty)
          Text(
              state.forecast == null
                  ? 'The forecast is not available.'
                  : 'Come back tomorrow morning for the next forecast.',
              style: BBText.body.copyWith(color: c.muted)),
        for (final h in hours.take(9))
          _hourRow(c, h.hour as int, state.outdoorAt(h.hour as int),
              h.feelsLike as int? ?? h.temperature as int, h.rainChance as int),
      ],
    );
  }

  Widget _hourRow(
      BBColors c, int hour, OutdoorAdvice advice, int feels, int rain) {
    final (icon, color) = switch (advice.level) {
      OutdoorLevel.good => (Icons.check_circle_outline_rounded, c.good),
      OutdoorLevel.care => (Icons.warning_amber_rounded, c.warn),
      OutdoorLevel.avoid => (Icons.do_not_disturb_on_outlined, c.link),
    };
    return Tooltip(
      message: advice.reasons.isEmpty
          ? advice.level.label
          : advice.reasons.join('. '),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: MergeSemantics(
          child: Row(children: [
            SizedBox(
                width: 56,
                child: Text(formatHour(hour),
                    style: BBText.bodyStrong.copyWith(color: c.ink))),
            Icon(icon,
                size: 18, color: color, semanticLabel: advice.level.label),
            const SizedBox(width: 10),
            Expanded(
                child: Text('Feels like $feels°F',
                    style: BBText.body.copyWith(color: c.ink))),
            Text('$rain% rain', style: BBText.caption.copyWith(color: c.muted)),
          ]),
        ),
      ),
    );
  }

  static String _clock(DateTime t) => formatMinute(t.hour * 60 + t.minute);
}

/// An alert in the National Weather Service's own words.
class _AlertCard extends StatefulWidget {
  const _AlertCard(this.alert);

  final WeatherAlert alert;

  @override
  State<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends State<_AlertCard> {
  bool _open = false;

  /// The official headline does not say when the weather starts.
  static String? _period(WeatherAlert alert) =>
      switch ((alert.starts, alert.ends)) {
        (final from?, final to?) =>
          '${formatMoment(from)} to ${formatMoment(to)}',
        (final from?, null) => 'From ${formatMoment(from)}',
        (null, final to?) => 'Until ${formatMoment(to)}',
        (null, null) => null,
      };

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final alert = widget.alert;
    final color = alert.serious ? c.link : c.warn;
    return GlassCard(
      borderColor: color,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.warning_amber_rounded, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heading(alert.event, style: BBText.h3),
              const SizedBox(height: 4),
              if (_period(alert) case final period?)
                Text(period, style: BBText.bodyStrong.copyWith(color: c.ink)),
              Text(alert.headline, style: BBText.body.copyWith(color: c.ink)),
              if (_open) ...[
                const SizedBox(height: 12),
                CopyText(alert.description,
                    style: BBText.body.copyWith(color: c.ink)),
                if (alert.instruction.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  CopyText(alert.instruction,
                      style: BBText.bodyStrong.copyWith(color: c.ink)),
                ],
              ],
              const SizedBox(height: 4),
              Wrap(spacing: 16, children: [
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => setState(() => _open = !_open),
                  child: Text(_open ? 'Show less' : 'Read the full alert'),
                ),
                const OutsideLink(
                    'Open weather.gov', WeatherAlert.officialPage),
              ]),
              Text(
                  'From ${alert.sender}. BargainByte does not change the '
                  'wording.',
                  style: BBText.caption.copyWith(color: c.muted)),
            ],
          ),
        ),
      ]),
    );
  }
}
