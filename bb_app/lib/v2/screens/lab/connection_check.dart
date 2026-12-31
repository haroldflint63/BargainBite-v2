import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../satellite/imaging_passes.dart';
import '../../satellite/orbit.dart';
import '../../services/open_data.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// How many satellites of a network are up, out of how many are listed.
typedef Overhead = ({int above, int listed});

/// Puts four things side by side that are easy to mix up: a satellite in the
/// sky, the delay that physics allows, the connection that was measured, and
/// whether anyone sells service here.
class ConnectionCheck extends StatefulWidget {
  const ConnectionCheck({super.key, this.countOverhead, this.measure});

  /// Replace the network in tests.
  final Future<Overhead?> Function()? countOverhead;
  final Future<int?> Function()? measure;

  @override
  State<ConnectionCheck> createState() => _ConnectionCheckState();
}

class _ConnectionCheckState extends State<ConnectionCheck> {
  /// Lower satellites are often behind buildings and trees.
  static const _lowestElevation = 25.0;
  static const _tries = 3;

  bool _busy = false;
  bool _done = false;
  Overhead? _overhead;
  int? _milliseconds;

  Future<void> _check() async {
    setState(() => _busy = true);
    final overhead =
        (widget.countOverhead ?? () => _count(context.read<OpenData>()))();
    final measured = await (widget.measure ?? _measure)();
    final counted = await overhead;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = true;
      _overhead = counted;
      _milliseconds = measured;
    });
  }

  static Future<Overhead?> _count(OpenData data) async {
    final reply = await data.get(
      'orbit.leo',
      Uri.https('celestrak.org', '/NORAD/elements/gp.php',
          {'GROUP': 'kuiper', 'FORMAT': 'JSON'}),
      freshFor: const Duration(hours: 12),
      keepFor: const Duration(days: 3),
    );
    final rows = reply?.json;
    if (rows is! List) return null;
    final orbits = rows.map(Orbit.fromJson).nonNulls.toList();
    final now = DateTime.now().toUtc();
    return (
      above: orbits
          .where((o) =>
              (o.over(now)?.elevationFrom(campusPoint) ?? -90) >=
              _lowestElevation)
          .length,
      listed: orbits.length,
    );
  }

  /// The median time to fetch a very small file from this site.
  static Future<int?> _measure() async {
    final client = http.Client();
    final times = <int>[];
    try {
      for (var i = 0; i < _tries; i++) {
        final clock = Stopwatch()..start();
        // A new address each time, so that no cache answers.
        final response = await client
            .get(Uri.base.resolve(
                '/version.json?t=${DateTime.now().microsecondsSinceEpoch}'))
            .timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) times.add(clock.elapsedMilliseconds);
      }
    } on Exception {
      // Offline. The times so far still count.
    } finally {
      client.close();
    }
    return times.isEmpty ? null : (times..sort())[times.length ~/ 2];
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final overhead = _overhead;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_done)
          GlassCard(
            child: Column(children: [
              _row(
                c,
                'Amazon Leo satellites above campus',
                overhead == null ? 'No answer' : '${overhead.above}',
                overhead == null
                    ? 'CelesTrak did not send the orbits.'
                    : 'Predicted from public orbits. Counts those at least '
                        '${_lowestElevation.round()}° above the horizon, out '
                        'of ${overhead.listed} listed.',
              ),
              _row(
                c,
                'Your connection to BargainByte',
                _milliseconds == null ? 'No answer' : '$_milliseconds ms',
                'Measured now, on the network you are using. The middle one '
                    'of $_tries requests.',
              ),
              _row(
                c,
                'Satellite internet for sale on campus',
                'Unknown',
                'No public source says so. A satellite overhead does not mean '
                    'that there is coverage, capacity or a plan to buy.',
              ),
            ]),
          ),
        if (_done) const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _check,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.network_check_rounded, size: 20),
          label: Text(_done ? 'Check again' : 'Check now'),
        ),
      ],
    );
  }

  Widget _row(BBColors c, String label, String value, String about) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: BBText.bodyStrong.copyWith(color: c.ink)),
                const SizedBox(height: 2),
                Text(about, style: BBText.caption.copyWith(color: c.muted)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(value, style: BBText.h3.copyWith(color: c.ink)),
        ]),
      );
}
