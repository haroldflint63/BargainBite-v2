import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/csun_data.dart';
import '../data/deals_repository.dart';
import '../data/models.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';

/// Interactive map of CSUN dining venues + nearby deals.
///
/// Uses OpenStreetMap tiles (no API key) so it just works on web.
/// Centered on the Oviatt Library; tap any pin to see details.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _csunCenter = LatLng(34.23950, -118.52850);

  final _mapController = MapController();
  String _filter = 'All'; // All / Open now / Matador $ / Deals
  String? _selectedId; // currently selected venue id
  String? _selectedDealId;

  List<Deal> _deals = const [];
  bool _loadingDeals = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDeals());
  }

  Future<void> _loadDeals() async {
    if (!mounted) return;
    final repo = context.read<DealsRepository>();
    final list = await repo.fetchDeals();
    if (!mounted) return;
    setState(() {
      _deals = list;
      _loadingDeals = false;
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  // ---- Filtering ----

  List<CsunVenue> _visibleVenues() {
    final hour = DateTime.now().hour;
    return CsunDining.venues.where((v) {
      switch (_filter) {
        case 'Open now':
          return v.isOpenAt(hour);
        case 'Matador \$':
          return v.acceptsDiningDollars;
        case 'Deals':
          return false; // deals handled separately
        default:
          return true;
      }
    }).toList();
  }

  List<Deal> _visibleDeals() {
    if (_filter == 'Deals' || _filter == 'All') return _deals;
    return const [];
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final venues = _visibleVenues();
    final deals = _visibleDeals();

    final venueMarkers = venues.map((v) => _venuePin(v)).toList();
    final dealMarkers = deals.map((d) => _dealPin(d)).toList();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Stack(
          children: [
            // Map fills the screen.
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: _csunCenter,
                  initialZoom: 17.2,
                  minZoom: 14,
                  maxZoom: 19,
                  interactionOptions:
                      InteractionOptions(flags: ~InteractiveFlag.rotate),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.csun.bargainbite',
                    maxZoom: 19,
                  ),
                  // CSUN ring highlight
                  CircleLayer(circles: [
                    CircleMarker(
                      point: _csunCenter,
                      radius: 280,
                      useRadiusInMeter: true,
                      color: BBTokens.csunRed.withValues(alpha: 0.05),
                      borderColor: BBTokens.csunRed.withValues(alpha: 0.4),
                      borderStrokeWidth: 1.5,
                    ),
                  ]),
                  MarkerLayer(markers: [...dealMarkers, ...venueMarkers]),
                ],
              ),
            ),

            // Top header + filter chips.
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _topBar(c, venues.length, deals.length),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip(c, 'All'),
                      const SizedBox(width: 8),
                      _chip(c, 'Open now'),
                      const SizedBox(width: 8),
                      _chip(c, 'Matador \$'),
                      const SizedBox(width: 8),
                      _chip(c, 'Deals'),
                    ]),
                  ),
                ],
              ),
            ),

            // Floating action: recenter / locate.
            Positioned(
              right: 14,
              bottom: _selectedId != null || _selectedDealId != null
                  ? 250
                  : 28,
              child: Column(
                children: [
                  _fab(c, Icons.add_rounded, () {
                    final z = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center,
                        (z + 1).clamp(14, 19));
                  }),
                  const SizedBox(height: 8),
                  _fab(c, Icons.remove_rounded, () {
                    final z = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center,
                        (z - 1).clamp(14, 19));
                  }),
                  const SizedBox(height: 12),
                  _fab(c, Icons.my_location_rounded, () {
                    _mapController.move(_csunCenter, 17.2);
                    setState(() {
                      _selectedId = null;
                      _selectedDealId = null;
                    });
                  }, color: BBTokens.csunRed),
                ],
              ),
            ),

            // Bottom selection panel.
            if (_selectedId != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 16,
                child: _venueCard(c).animate().slideY(
                      begin: 0.2,
                      end: 0,
                      duration: 220.ms,
                      curve: Curves.easeOutCubic,
                    ),
              )
            else if (_selectedDealId != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 16,
                child: _dealCard(c).animate().slideY(
                      begin: 0.2,
                      end: 0,
                      duration: 220.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- Pins ----

  Marker _venuePin(CsunVenue v) {
    final selected = v.id == _selectedId;
    return Marker(
      point: LatLng(v.lat, v.lng),
      width: selected ? 56 : 40,
      height: selected ? 56 : 40,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedId = v.id;
            _selectedDealId = null;
          });
          _mapController.move(LatLng(v.lat, v.lng), 17.5);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: v.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: v.color.withValues(alpha: 0.45),
                blurRadius: selected ? 16 : 8,
                spreadRadius: selected ? 2 : 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(_iconForKind(v.kind),
              color: Colors.white, size: selected ? 22 : 16),
        ),
      ),
    );
  }

  Marker _dealPin(Deal d) {
    final selected = d.id == _selectedDealId;
    return Marker(
      point: LatLng(d.store.lat, d.store.lng),
      width: selected ? 64 : 48,
      height: selected ? 64 : 48,
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedDealId = d.id;
            _selectedId = null;
          });
          _mapController.move(LatLng(d.store.lat, d.store.lng), 17.5);
        },
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: BBTokens.csunRed,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: BBTokens.csunRed.withValues(alpha: 0.4),
                blurRadius: selected ? 14 : 6,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_offer_rounded,
                  size: 12, color: Colors.white),
              const SizedBox(width: 4),
              Text('\$${d.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForKind(String kind) {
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

  // ---- Top bar + chips ----

  Widget _topBar(BBColors c, int venueCount, int dealCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: BBTokens.csunRed.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.map_rounded,
              size: 16, color: BBTokens.csunRed),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CSUN Campus Map',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              Text(
                  _loadingDeals
                      ? 'Loading live deals…'
                      : '$venueCount venues · $dealCount deals nearby',
                  style: BBText.caption.copyWith(color: c.muted)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _chip(BBColors c, String label) {
    final active = _filter == label;
    return GestureDetector(
      onTap: () => setState(() {
        _filter = label;
        _selectedId = null;
        _selectedDealId = null;
      }),
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? BBTokens.csunRed : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: active ? BBTokens.csunRed : c.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
            ),
          ],
        ),
        child: Text(label,
            style: BBText.caption.copyWith(
                color: active ? Colors.white : c.ink,
                fontWeight: FontWeight.w800)),
      ),
    );
  }

  Widget _fab(BBColors c, IconData icon, VoidCallback onTap, {Color? color}) {
    return Material(
      color: c.surface,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: color ?? c.ink, size: 20),
        ),
      ),
    );
  }

  // ---- Selection cards ----

  Widget _venueCard(BBColors c) {
    final v = CsunDining.byId(_selectedId!);
    final hour = DateTime.now().hour;
    final open = v.isOpenAt(hour);
    final dist = _distanceMeters(_csunCenter, LatLng(v.lat, v.lng));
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
              child: Icon(_iconForKind(v.kind), color: v.color, size: 20),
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
              onPressed: () => setState(() => _selectedId = null),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _badge(
                  c,
                  open ? Icons.check_circle_rounded : Icons.schedule_rounded,
                  open ? 'Open · ${v.openHour}–${v.closeHour}' : 'Closed',
                  open ? BBTokens.successGreen : Colors.orange),
              if (v.acceptsDiningDollars)
                _badge(c, Icons.credit_card_rounded, 'Matador \$',
                    const Color(0xFFE85D2C)),
              _badge(c, Icons.timer_rounded, '${v.minutesToServe}m wait',
                  c.brand),
              _badge(c, Icons.directions_walk_rounded,
                  '${(dist).round()}m walk', c.muted),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: GradientButton(
                label: 'Get directions',
                icon: Icons.directions_rounded,
                onPressed: () {
                  final uri = Uri.parse(
                      'https://www.google.com/maps/dir/?api=1&destination=${v.lat},${v.lng}');
                  launchUrl(uri, mode: LaunchMode.platformDefault);
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _dealCard(BBColors c) {
    final d = _deals.firstWhere((x) => x.id == _selectedDealId);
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
              onPressed: () => setState(() => _selectedDealId = null),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _badge(c, Icons.attach_money_rounded,
                '\$${d.price.toStringAsFixed(2)}', BBTokens.csunRed),
            _badge(c, Icons.local_fire_department_rounded,
                '${d.calories} kcal', Colors.orange),
            _badge(c, Icons.fitness_center_rounded,
                '${d.proteinGrams}g protein', c.brand),
            if (d.savingsPct != null)
              _badge(
                  c,
                  Icons.trending_down_rounded,
                  '${d.savingsPct!.round()}% off',
                  BBTokens.successGreen),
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
            onPressed: () {
              final uri = Uri.parse(
                  'https://www.google.com/maps/dir/?api=1&destination=${d.store.lat},${d.store.lng}');
              launchUrl(uri, mode: LaunchMode.platformDefault);
            },
          ),
        ],
      ),
    );
  }

  Widget _badge(BBColors c, IconData icon, String label, Color color) {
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
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800)),
      ]),
    );
  }

  // Approximate haversine distance in meters.
  double _distanceMeters(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.pi / 180;
    final lat1 = a.latitude * math.pi / 180;
    final lat2 = b.latitude * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(h));
  }
}
