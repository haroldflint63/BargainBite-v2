import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../campus/campus_map.dart';
import '../../campus/shade.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

enum MapLayer {
  deals('Deal prices', 'The lowest deal price at each place.'),
  classes('My classes', 'Buildings where you have class.'),
  shade('Shade estimate',
      'From building heights, mapped trees and the sun. Clouds are left out.'),
  steps(
      'Steps and checked paths',
      'Stairs, and paths marked wheelchair accessible in OpenStreetMap. '
          'Most paths have no information.'),
  aerial('Aerial photo', 'From the U.S. Geological Survey.'),
  plants('Vegetation', 'Greenness seen by the Sentinel-2 satellite.');

  const MapLayer(this.label, this.about);
  final String label;
  final String about;
}

/// Lets the student choose [layers]. [onChanged] runs after every change.
Future<void> showLayerPanel(
  BuildContext context,
  Set<MapLayer> layers,
  VoidCallback onChanged,
) =>
    showPanel(
      context,
      (context) => StatefulBuilder(
        builder: (context, update) {
          final c = BBColors.of(context);
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Semantics(
                header: true,
                child:
                    Text('Map layers', style: BBText.h2.copyWith(color: c.ink)),
              ),
              const SizedBox(height: 8),
              for (final layer in MapLayer.values)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(layer.label),
                  subtitle: Text(layer.about,
                      style: BBText.caption.copyWith(color: c.muted)),
                  value: layers.contains(layer),
                  onChanged: (on) => update(() {
                    on ? layers.add(layer) : layers.remove(layer);
                    onChanged();
                  }),
                ),
            ],
          );
        },
      ),
      width: 460,
    );

/// Draws a [ShadeGrid] over the map.
class ShadeLayer extends StatefulWidget {
  const ShadeLayer({super.key, required this.map, required this.shade});

  final CampusMap map;
  final ShadeGrid shade;

  @override
  State<ShadeLayer> createState() => _ShadeLayerState();
}

class _ShadeLayerState extends State<ShadeLayer> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _draw();
  }

  @override
  void didUpdateWidget(ShadeLayer old) {
    super.didUpdateWidget(old);
    if (old.shade != widget.shade) _draw();
  }

  void _draw() {
    final shade = widget.shade;
    final pixels = Uint8List(shade.columns * shade.rows * 4);
    for (var row = 0; row < shade.rows; row++) {
      // The grid starts in the south, and an image starts at the top.
      final line = (shade.rows - 1 - row) * shade.columns;
      for (var column = 0; column < shade.columns; column++) {
        if (shade.darkCell(column, row)) pixels[(line + column) * 4 + 3] = 255;
      }
    }
    ui.decodeImageFromPixels(
        pixels, shade.columns, shade.rows, ui.PixelFormat.rgba8888, (image) {
      if (!mounted || shade != widget.shade) return image.dispose();
      setState(() {
        _image?.dispose();
        _image = image;
      });
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final shade = widget.shade;
    const cell = ShadeGrid.cell;
    return MobileLayerTransformer(
      child: CustomPaint(
        size: camera.size,
        painter: _ShadePainter(
          _image,
          Rect.fromPoints(
            camera.latLngToScreenOffset(widget.map.toLatLng(0, 0)),
            camera.latLngToScreenOffset(
                widget.map.toLatLng(shade.columns * cell, shade.rows * cell)),
          ),
        ),
      ),
    );
  }
}

class _ShadePainter extends CustomPainter {
  _ShadePainter(this.image, this.area);

  final ui.Image? image;
  final Rect area;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      area,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.black.withValues(alpha: 0.38),
    );
  }

  @override
  bool shouldRepaint(_ShadePainter old) =>
      old.image != image || old.area != area;
}

/// The vegetation picture made by `tools/satellite/ndvi.py`.
class Vegetation {
  const Vegetation({
    required this.observed,
    required this.greenShare,
    required this.bounds,
  });

  factory Vegetation.fromJson(Map<String, dynamic> json) {
    final box = (json['box'] as List).cast<num>();
    return Vegetation(
      observed: DateTime.parse(json['observed'] as String),
      greenShare: (json['green_share'] as num).toDouble(),
      bounds: LatLngBounds(LatLng(box[1].toDouble(), box[0].toDouble()),
          LatLng(box[3].toDouble(), box[2].toDouble())),
    );
  }

  static const picture = AssetImage('assets/campus/ndvi.png');

  /// The picture's colors, from bare ground to dense plants.
  static const scale = [
    Color(0xFFDECBA4),
    Color(0xFFD9D982),
    Color(0xFF8CBE5A),
    Color(0xFF288C3C),
    Color(0xFF005A2D)
  ];

  static Future<Vegetation>? _loading;
  static Future<Vegetation> load() => _loading ??= rootBundle
      .loadString('assets/campus/ndvi.json')
      .then((text) =>
          Vegetation.fromJson(jsonDecode(text) as Map<String, dynamic>));

  final DateTime observed;

  /// The share of the picture where the index is above 0.4.
  final double greenShare;
  final LatLngBounds bounds;
}
