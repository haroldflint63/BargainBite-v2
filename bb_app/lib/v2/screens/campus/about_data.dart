import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/bb_state.dart';
import '../../data/conditions.dart';
import '../../data/csun_data.dart';
import '../../router.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/responsive_grid.dart';

/// What the data changes in the app, and one thing it does not.
class HowDataHelps extends StatelessWidget {
  const HowDataHelps({super.key});

  static const _uses = [
    (
      Icons.route_outlined,
      'Shadier walks',
      'Satellite sunlight, building heights and mapped trees tell the map '
          'which route keeps you out of the sun.',
    ),
    (
      Icons.restaurant_outlined,
      'Food that fits the weather',
      'The forecast moves warm meals up when it is cold, food that needs no '
          'heat up when it is hot, and long walks down in rain or heat.',
    ),
    (
      Icons.insights_outlined,
      'What did not help',
      'We tried adding satellite sunlight to the food ranking. On simulated '
          'students the best guess was right 22.2% of the time with it and '
          '22.1% without, which is no real difference. So the ranking does '
          'not use it.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
            title: 'How satellite data improves your recommendations'),
        ResponsiveGrid(minColumnWidth: 280, gap: 16, children: [
          for (final (icon, title, text) in _uses)
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: c.muted),
                  const SizedBox(height: 10),
                  Text(title, style: BBText.h3.copyWith(color: c.ink)),
                  const SizedBox(height: 4),
                  Text(text, style: BBText.body.copyWith(color: c.muted)),
                ],
              ),
            ),
        ]),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => context.read<AppNav>().open(AppPage.map),
          icon: const Icon(Icons.map_outlined, size: 20),
          label: const Text('Find a shady walk'),
        ),
      ],
    );
  }
}

/// Every source: what it is, how old it can be and what it cannot tell.
class AboutData extends StatelessWidget {
  const AboutData({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final now = state.conditions;
    String status(Reading<Object>? r) => r == null
        ? 'Not available now'
        : '${r.kind.label}, read at '
            '${formatMinute(r.fetchedAt.hour * 60 + r.fetchedAt.minute)}';
    final sources = [
      (
        'Sunlight',
        status(now.sunlight),
        'NOAA GOES satellites, turned into sunlight at the ground by '
            'Open-Meteo. One value covers about 2 km, so it cannot see a '
            'single tree or building. The split between direct and scattered '
            'light is calculated, not measured.',
        'https://open-meteo.com/en/docs/satellite-radiation-api',
      ),
      (
        'Forecast',
        state.forecast == null ? 'Not available now' : 'Forecast',
        'Open-Meteo combines national weather models. Temperature is the air, '
            'not the ground, and a paved path can be much hotter.',
        'https://open-meteo.com/en/docs',
      ),
      (
        'Alerts',
        status(now.alerts),
        'National Weather Service, Los Angeles office. Shown in its own words. '
            'In an emergency, follow official instructions.',
        WeatherAlert.officialPage,
      ),
      (
        'Air quality',
        status(now.air),
        'A European computer model (CAMS), about 45 km across here. Smoke or '
            'dust near campus can differ. AirNow has readings from sensors.',
        'https://www.airnow.gov/?city=Northridge&state=CA&country=USA',
      ),
      (
        'Cloud pictures',
        'Published about an hour after they are taken',
        'NOAA GOES-West through NASA GIBS.',
        'https://nasa-gibs.github.io/gibs-api-docs/',
      ),
      (
        'Plant life',
        'Historical, one clear day',
        'ESA Sentinel-2, 10 m squares. It passes every few days, so the app '
            'ships one processed picture instead of a live one.',
        'https://dataspace.copernicus.eu/explore-data/data-collections/sentinel-data/sentinel-2',
      ),
      (
        'Open or closed',
        status(now.dining),
        "CSUN's own app page. When it cannot be read, the app uses planned "
            'hours and says so.',
        CsunDining.officialPage,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'About this data'),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (name, state, about, link) in sources)
              ExpansionTile(
                shape: const Border(),
                title:
                    Text(name, style: BBText.bodyStrong.copyWith(color: c.ink)),
                subtitle:
                    Text(state, style: BBText.caption.copyWith(color: c.muted)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(about, style: BBText.body.copyWith(color: c.ink)),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => launchUrl(Uri.parse(link)),
                    child: const Text('Open the source'),
                  ),
                ],
              ),
          ]),
        ),
      ],
    );
  }
}
