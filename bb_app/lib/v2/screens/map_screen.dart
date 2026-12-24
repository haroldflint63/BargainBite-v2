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
import 'map/map_cards.dart';
import 'map/pin_layout.dart';
import 'map/venue_list.dart';

/// Interactive map of CSUN dining venues + nearby deals.
///
/// Uses OpenStreetMap tiles (no API key) so it just works on web.
/// Centered on campus; tap any pin to see details.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _csunCenter = LatLng(34.23950, -118.52850);

  /// About one pin's width at the starting zoom.
  static const _pinGapMeters = 36.0;

  final _mapController = MapController();
  String _filter = 'Places'; // Places / Open now / Deals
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
        case 'Deals':
          return false; // deals handled separately
        default:
          return true;
      }
    }).toList();
  }

  List<Deal> _visibleDeals() {
    if (_filter == 'Deals') return _deals;
    return const [];
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final venues = _visibleVenues();
    final deals = _visibleDeals();

    final positions = spreadPins(
      [for (final v in venues) LatLng(v.lat, v.lng)],
      gapMeters: _pinGapMeters,
    );
    final venueMarkers = [
      for (final (i, v) in venues.indexed) _venuePin(v, positions[i]),
    ];
    final dealMarkers = deals.map((d) => _dealPin(d)).toList();

    final wide = MediaQuery.sizeOf(context).width >= BBBreakpoints.wide;
    final hasSelection = _selectedId != null || _selectedDealId != null;
    final showStrip = !wide && !hasSelection && venues.isNotEmpty;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Row(children: [
          if (wide && venues.isNotEmpty)
            SizedBox(
              width: 300,
              child: VenueList(
                venues: venues,
                selectedId: _selectedId,
                onSelect: _select,
                axis: Axis.vertical,
              ),
            ),
          Expanded(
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
                    MarkerLayer(markers: [...venueMarkers, ...dealMarkers]),
                    SimpleAttributionWidget(
                      source: const Text('OpenStreetMap contributors'),
                      alignment: Alignment.bottomLeft,
                      onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright')),
                    ),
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
                        _chip(c, 'Places'),
                        const SizedBox(width: 8),
                        _chip(c, 'Open now'),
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
                bottom: hasSelection ? 250 : (showStrip ? 112 : 28),
                child: Column(
                  children: [
                    _fab(c, Icons.add_rounded, () {
                      final z = _mapController.camera.zoom;
                      _mapController.move(
                          _mapController.camera.center, (z + 1).clamp(14, 19));
                    }),
                    const SizedBox(height: 8),
                    _fab(c, Icons.remove_rounded, () {
                      final z = _mapController.camera.zoom;
                      _mapController.move(
                          _mapController.camera.center, (z - 1).clamp(14, 19));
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

              if (showStrip)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 28,
                  height: 72,
                  child: VenueList(
                    venues: venues,
                    selectedId: _selectedId,
                    onSelect: _select,
                    axis: Axis.horizontal,
                  ),
                ),

              // Bottom selection panel.
              if (_selectedId != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 16,
                  child: VenueCard(
                    venue: CsunDining.byId(_selectedId!),
                    center: _csunCenter,
                    onClose: () => setState(() => _selectedId = null),
                  ).animate().slideY(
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
                  child: MapDealCard(
                    deal: _deals.firstWhere((d) => d.id == _selectedDealId),
                    onClose: () => setState(() => _selectedDealId = null),
                  ).animate().slideY(
                        begin: 0.2,
                        end: 0,
                        duration: 220.ms,
                        curve: Curves.easeOutCubic,
                      ),
                ),
            ],
          )),
        ]),
      ),
    );
  }

  // ---- Pins ----

  void _select(CsunVenue v) {
    setState(() {
      _selectedId = v.id;
      _selectedDealId = null;
    });
    _mapController.move(LatLng(v.lat, v.lng), 17.5);
  }

  Marker _venuePin(CsunVenue v, LatLng position) {
    final selected = v.id == _selectedId;
    return Marker(
      point: position,
      width: selected ? 56 : 40,
      height: selected ? 56 : 40,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => _select(v),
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
          child: Icon(venueIcon(v.kind),
              color: Colors.white, size: selected ? 22 : 16),
        ),
      ),
    );
  }

  Marker _dealPin(Deal d) {
    final selected = d.id == _selectedDealId;
    // Spread out deals at the same store so each pin can be tapped.
    final sameStore = _deals
        .takeWhile((x) => x.id != d.id)
        .where((x) => x.store.id == d.store.id)
        .length;
    return Marker(
      point: LatLng(d.store.lat, d.store.lng + sameStore * 0.0002),
      width: 76,
      height: 32,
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
              Text('\$${d.price.toStringAsFixed(2)}',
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
          child:
              const Icon(Icons.map_rounded, size: 16, color: BBTokens.csunRed),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CSUN Campus Map',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              Text(
                  _filter == 'Deals'
                      ? (_loadingDeals ? 'Loading deals…' : '$dealCount deals')
                      : '$venueCount places to eat',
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
          border: Border.all(color: active ? BBTokens.csunRed : c.divider),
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
}
