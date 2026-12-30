import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/campus_time.dart';
import '../../data/csun_data.dart';
import '../../services/satellite_images.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// The newest picture of Southern California from space, and the last four
/// hours as an animation when the student presses Play.
class SatelliteView extends StatefulWidget {
  const SatelliteView({super.key});

  @override
  State<SatelliteView> createState() => _SatelliteViewState();
}

class _SatelliteViewState extends State<SatelliteView> {
  final _images = SatelliteImages();
  List<SatelliteFrame> _frames = const [];
  int _index = 0;
  bool _loading = true;
  bool _loadingAll = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (context.read<BBAppState>().usesNetwork) {
      _loadLatest();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _images.dispose();
    super.dispose();
  }

  Future<void> _loadLatest() async {
    setState(() => _loading = true);
    final frame = await _images.latest(DateTime.now().toUtc());
    if (!mounted) return;
    setState(() {
      _loading = false;
      _frames = [if (frame != null) frame];
      _index = 0;
    });
  }

  Future<void> _play() async {
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    if (_frames.length == 1) {
      setState(() => _loadingAll = true);
      final frames = await _images.before(_frames.single);
      if (!mounted) return;
      await Future.wait([
        for (final f in frames) precacheImage(MemoryImage(f.image), context),
      ]);
      if (!mounted) return;
      setState(() {
        _loadingAll = false;
        _frames = frames;
        _index = 0;
      });
    }
    setState(() {
      _timer = Timer.periodic(const Duration(milliseconds: 700),
          (_) => setState(() => _index = (_index + 1) % _frames.length));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Clouds from space', style: BBText.h3.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(BBTokens.r12),
            child: AspectRatio(
              aspectRatio: SatelliteImages.aspectRatio,
              child: _picture(c),
            ),
          ),
          if (_frames.isNotEmpty) ...[
            const SizedBox(height: 8),
            _controls(c),
          ],
          const SizedBox(height: 8),
          Text(
              'NOAA GOES-West, through NASA GIBS. Color by day. At night, '
              'clouds are infrared and the orange dots are city lights. The '
              'white ring is campus.',
              style: BBText.caption.copyWith(color: c.muted)),
        ],
      ),
    );
  }

  Widget _picture(BBColors c) {
    if (_loading) return const SkeletonBox(height: double.infinity, radius: 0);
    if (_frames.isEmpty) {
      return ColoredBox(
        color: c.divider,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const DataTag(DataKind.unavailable),
            const SizedBox(height: 8),
            TextButton(onPressed: _loadLatest, child: const Text('Try again')),
          ]),
        ),
      );
    }
    final frame = _frames[_index];
    return Semantics(
      image: true,
      label: 'Satellite picture of clouds over Southern California at '
          '${_time(frame.time)}',
      child: Stack(fit: StackFit.expand, children: [
        Image.memory(frame.image, fit: BoxFit.cover, gaplessPlayback: true),
        Align(
          alignment: const Alignment(
            (-118.53 - SatelliteImages.west) /
                    (SatelliteImages.east - SatelliteImages.west) *
                    2 -
                1,
            (SatelliteImages.north - 34.24) /
                    (SatelliteImages.north - SatelliteImages.south) *
                    2 -
                1,
          ),
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _controls(BBColors c) => Row(children: [
        OutlinedButton.icon(
          onPressed: _loadingAll ? null : _play,
          icon: Icon(
              _timer == null ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 20),
          label: Text(_loadingAll
              ? 'Loading'
              : _timer == null
                  ? 'Play 4 hours'
                  : 'Pause'),
        ),
        const SizedBox(width: 12),
        if (_frames.length > 1)
          Expanded(
            child: Slider(
              value: _index.toDouble(),
              max: _frames.length - 1,
              divisions: _frames.length - 1,
              label: _time(_frames[_index].time),
              semanticFormatterCallback: (v) => _time(_frames[v.round()].time),
              onChanged: (v) => setState(() {
                _timer?.cancel();
                _timer = null;
                _index = v.round();
              }),
            ),
          )
        else
          const Spacer(),
        Text(_time(_frames[_index].time),
            style: BBText.bodyStrong.copyWith(color: c.ink)),
      ]);

  static String _time(DateTime utc) {
    final t = utcToCampus(utc);
    return formatMinute(t.hour * 60 + t.minute);
  }
}
