import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../campus/campus_map.dart';
import '../campus/route_finder.dart';
import '../campus/walk_planner.dart';
import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../nav.dart';
import '../services/device_location.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/choice_field.dart';
import '../widgets/outside_link.dart';
import 'map/map_layers.dart';
import 'map/place_details.dart';
import 'map/place_list.dart';
import 'map/venue_icon.dart';
import 'map/venue_pins.dart';

/// Places to eat, with walking routes along mapped campus paths.
///
/// A list and a map side by side on wide screens. On phones the map fills the
/// screen and the list is a sheet that can be pulled up.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.showMap = true});

  /// False in tests, which must not download map tiles.
  final bool showMap;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  static const _startZoom = 16.6;

  /// About ten minutes on foot, in a straight line.
  static const _shortWalk = 700.0;

  /// Farther away than this is off campus.
  static const _campusReach = 400.0;

  final _map = MapController();
  final _search = TextEditingController();
  final _sheet = DraggableScrollableController();
  late final AnimationController _flight;
  late LatLng _flyFrom, _flyEnd;
  late double _zoomFrom, _zoomEnd;

  final _filters = <PlaceFilter>{};
  final _layers = <MapLayer>{};
  WalkPlanner? _planner;
  Vegetation? _vegetation;
  CsunVenue? _selected;
  LatLng? _here;
  bool _locating = false;
  RouteChoice _choice = RouteChoice.fastest;
  DateTime? _time;

  @override
  void initState() {
    super.initState();
    _flight = AnimationController(vsync: this, duration: BBTokens.slow)
      ..addListener(_moveCamera);
    CampusMap.load().then((map) {
      if (mounted) setState(() => _planner = WalkPlanner(map));
    });
    Vegetation.load().then((v) {
      if (mounted) setState(() => _vegetation = v);
    });
    final nav = context.read<AppNav?>();
    if (nav?.takeVenue() case final id?) {
      _selected = CsunDining.byId(id);
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    _map.dispose();
    _search.dispose();
    _sheet.dispose();
    super.dispose();
  }

  // ---- Camera ----

  void _flyTo(LatLng center, double zoom) {
    if (!widget.showMap) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(center, zoom);
      return;
    }
    _flyFrom = _map.camera.center;
    _zoomFrom = _map.camera.zoom;
    _flyEnd = center;
    _zoomEnd = zoom;
    _flight.forward(from: 0);
  }

  /// Quick taps add up, because each one starts from where the last will end.
  void _zoomBy(int steps) {
    final moving = _flight.isAnimating;
    final camera = _map.camera;
    _flyTo(moving ? _flyEnd : camera.center,
        ((moving ? _zoomEnd : camera.zoom) + steps).clamp(14, 19).toDouble());
  }

  void _moveCamera() {
    final t = Curves.easeInOutCubic.transform(_flight.value);
    _map.move(
      LatLng(
        _flyFrom.latitude + (_flyEnd.latitude - _flyFrom.latitude) * t,
        _flyFrom.longitude + (_flyEnd.longitude - _flyFrom.longitude) * t,
      ),
      _zoomFrom + (_zoomEnd - _zoomFrom) * t,
    );
  }

  // ---- Choices ----

  LatLng _start(BBAppState state) =>
      _here ?? LatLng(state.home.lat, state.home.lng);

  void _select(CsunVenue venue) {
    setState(() => _selected = venue);
    // Show both ends of the walk.
    _show([LatLng(venue.lat, venue.lng)], maxZoom: 18);
  }

  void _show(List<LatLng> places, {required double maxZoom}) {
    if (!widget.showMap) return;
    final view = _fit(places, maxZoom: maxZoom).fit(_map.camera);
    _flyTo(view.center, view.zoom);
  }

  /// A view of [places] and the start, clear of the sheet and the buttons.
  CameraFit _fit(List<LatLng> places, {required double maxZoom}) =>
      CameraFit.coordinates(
        coordinates: [_start(context.read<BBAppState>()), ...places],
        padding: BBBreakpoints.isWide(context)
            ? const EdgeInsets.all(90)
            : EdgeInsets.fromLTRB(60, 90, 90,
                MediaQuery.sizeOf(context).height * _sheetMiddle + 40),
        maxZoom: maxZoom,
      );

  List<LatLng> _nearby() {
    final start = _start(context.read<BBAppState>());
    return [
      for (final v in CsunDining.venues)
        if (LatLng(v.lat, v.lng) case final place
            when const Distance().distance(start, place) < _shortWalk)
          place,
    ];
  }

  Future<void> _locate() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    final place = await deviceLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    final planner = _planner;
    if (place == null || planner == null) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Your location is not available. Choose a starting '
              'building instead.')));
    } else if (planner.map.nearest(place).meters > _campusReach) {
      messenger.showSnackBar(const SnackBar(
          content: Text('You are not on campus right now. Choose a starting '
              'building instead.')));
    } else {
      setState(() => _here = place);
      _flyTo(place, 17.5);
    }
  }

  List<CsunVenue> _places(BBAppState state) {
    final words = _search.text.toLowerCase().trim();
    return [
      for (final v in CsunDining.venues)
        if ('${v.name} ${v.kind} ${v.location.label}'
                .toLowerCase()
                .contains(words) &&
            _filters.every((f) => f.allows(v, state)))
          v,
    ]..sort((a, b) {
        final openA = state.openNow(a).open;
        if (openA != state.openNow(b).open) return openA ? -1 : 1;
        return a.walkFrom(state.home).compareTo(b.walkFrom(state.home));
      });
  }

  // ---- Layout ----

  static const _sheetMiddle = 0.42;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final time = _time ?? state.now();
    final selected = _selected;
    final routes = selected == null
        ? null
        : _planner?.routes(
            state, _start(state), LatLng(selected.lat, selected.lng), time);
    final places = _places(state);
    final map = _mapArea(state, c, places, routes?[_choice], time);

    Widget panel(ScrollController? scroll, {required bool sheet}) => PageList(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(20, sheet ? 0 : 20, 20, 32),
          children: [
            if (sheet)
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            if (selected == null)
              ..._list(state, c, places)
            else
              PlaceDetails(
                venue: selected,
                from: _start(state),
                fromLabel: _here == null ? state.home.label : 'where you are',
                routes: routes,
                choice: _choice,
                onChoice: (choice) => setState(() => _choice = choice),
                time: _time,
                onTime: (time) => setState(() => _time = time),
                onBack: () => setState(() => _selected = null),
              ),
          ],
        );

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, size) {
          if (BBBreakpoints.isWide(context)) {
            return Row(children: [
              SizedBox(
                  width: (size.maxWidth * 0.4).clamp(340, 560),
                  child: panel(null, sheet: false)),
              Expanded(child: map),
            ]);
          }
          return Stack(children: [
            Positioned.fill(child: map),
            DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: _sheetMiddle,
              minChildSize: 0.14,
              maxChildSize: 0.92,
              snap: true,
              snapSizes: const [_sheetMiddle],
              builder: (context, scroll) => Material(
                color: c.bg,
                elevation: 8,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                clipBehavior: Clip.antiAlias,
                child: panel(scroll, sheet: true),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  List<Widget> _list(BBAppState state, BBColors c, List<CsunVenue> places) => [
        const PageHeader(
            'Places to eat', 'Walking times follow mapped campus paths.'),
        Row(children: [
          ExcludeSemantics(
            child: Text('From', style: BBText.body.copyWith(color: c.muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: BuildingPicker(
              label: 'Walk from',
              onChanged: () => setState(() => _here = null),
            ),
          ),
        ]),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style:
                TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
            onPressed: _locating ? null : _locate,
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: Text(_locating
                ? 'Finding you'
                : _here == null
                    ? 'Start routes from my location'
                    : 'Routes start where you are'),
          ),
        ),
        const SizedBox(height: 4),
        SearchField(
          hint: 'Search places',
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        FilterRow(children: [
          for (final f in PlaceFilter.values)
            FilterChip(
              label: Text(f.label),
              selected: _filters.contains(f),
              onSelected: (on) =>
                  setState(() => on ? _filters.add(f) : _filters.remove(f)),
            ),
        ]),
        const SizedBox(height: 16),
        if (places.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No places match',
            message: 'Remove a filter or change the search.',
            actionLabel: 'Clear search and filters',
            onAction: () => setState(() {
              _search.clear();
              _filters.clear();
            }),
          ),
        for (final v in places)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PlaceCard(v, onTap: () => _select(v)),
          ),
      ];

  // ---- Map ----

  Widget _mapArea(BBAppState state, BBColors c, List<CsunVenue> places,
      WalkingRoute? route, DateTime time) {
    if (!widget.showMap) return ColoredBox(color: c.divider);
    final planner = _planner;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final aerial = _layers.contains(MapLayer.aerial);
    final shown = [
      ...places,
      if (_selected case final v? when !places.contains(v)) v,
    ];
    final classes = {
      if (_layers.contains(MapLayer.classes))
        for (final b in state.classes)
          if (!b.online) b.location,
    };
    return Stack(children: [
      Positioned.fill(
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(
            // A drag or pinch takes over from a moving camera.
            onPositionChanged: (_, byHand) {
              if (byHand) _flight.stop();
            },
            onMapReady: () {
              if (_selected case final v?) _select(v);
            },
            initialCameraFit: _fit(_nearby(), maxZoom: _startZoom),
            minZoom: 14,
            maxZoom: 19,
            backgroundColor: c.divider,
            interactionOptions:
                const InteractionOptions(flags: ~InteractiveFlag.rotate),
          ),
          children: [
            if (aerial)
              TileLayer(
                tileProvider: _tiles(),
                urlTemplate:
                    'https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/tile/{z}/{y}/{x}',
                maxNativeZoom: 16,
              )
            else
              TileLayer(
                tileProvider: _tiles(),
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'app.bargainbyte.csun',
                maxZoom: 19,
                tileBuilder: dark ? darkModeTileBuilder : null,
              ),
            if (_vegetation case final v?
                when _layers.contains(MapLayer.plants))
              OverlayImageLayer(overlayImages: [
                OverlayImage(
                    bounds: v.bounds,
                    opacity: 0.65,
                    imageProvider: Vegetation.picture),
              ]),
            if (planner != null && _layers.contains(MapLayer.shade))
              ShadeLayer(map: planner.map, shade: planner.shadeAt(time)),
            if (planner != null && _layers.contains(MapLayer.steps))
              PolylineLayer(polylines: _checkedPaths(planner.map, c)),
            if (route != null)
              PolylineLayer(polylines: [
                Polyline(
                  points: route.points,
                  color: c.brand,
                  strokeWidth: 5,
                  borderColor: Colors.white,
                  borderStrokeWidth: 2.5,
                  strokeCap: StrokeCap.round,
                  strokeJoin: StrokeJoin.round,
                ),
              ]),
            MarkerLayer(markers: [
              for (final b in classes)
                Marker(
                  point: LatLng(b.lat, b.lng),
                  width: 32,
                  height: 32,
                  child: Tooltip(
                    message: 'Class in ${b.label}',
                    child: _dot(c.ai, Icons.school_outlined),
                  ),
                ),
              Marker(
                point: _start(state),
                width: 28,
                height: 28,
                child: Tooltip(
                  message: _here == null
                      ? 'Start: ${state.home.label}'
                      : 'You are here',
                  child: _dot(c.satellite, Icons.my_location_rounded),
                ),
              ),
            ]),
            VenuePins({for (final v in shown) v: _pin(state, c, v)},
                selected: _selected),
          ],
        ),
      ),
      Positioned(
        top: 12,
        right: 12,
        child: Column(spacing: 8, children: [
          _button(c, Icons.layers_outlined, 'Choose map layers',
              () => showLayerPanel(context, _layers, () => setState(() {}))),
          _button(c, Icons.add_rounded, 'Zoom in', () => _zoomBy(1)),
          _button(c, Icons.remove_rounded, 'Zoom out', () => _zoomBy(-1)),
          _button(c, Icons.filter_center_focus_rounded, 'Show nearby places',
              () => _show(_nearby(), maxZoom: _startZoom)),
        ]),
      ),
      Positioned(
        top: 12,
        left: 12,
        right: 72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            _credit(c),
            if (_legend(c, time) case final legend?) legend,
          ],
        ),
      ),
    ]);
  }

  /// The browser keeps the map pictures, so the map needs no store of its own.
  static TileProvider _tiles() =>
      NetworkTileProvider(cachingProvider: const DisabledMapCachingProvider());

  /// Map credits must be readable without a tap.
  Widget _credit(BBColors c) => OutsideLink(
        [
          '© OpenStreetMap contributors',
          if (_layers.contains(MapLayer.aerial)) 'USGS The National Map',
          if (_layers.contains(MapLayer.plants))
            'Contains modified Copernicus Sentinel data 2026',
        ].join(' · '),
        'https://www.openstreetmap.org/copyright',
        iconSize: 12,
        style: TextButton.styleFrom(
          backgroundColor: c.surface.withValues(alpha: 0.9),
          foregroundColor: c.ink,
          textStyle: BBText.overline,
          minimumSize: const Size(0, 28),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          // Small to look at, but as easy to hit as the other buttons.
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BBTokens.r8)),
        ),
      );

  static List<Polyline> _checkedPaths(CampusMap map, BBColors c) => [
        for (final p in map.paths)
          if (p.kind == PathKind.steps || p.wheelchair == true)
            Polyline(
              points: [map.node(p.from), map.node(p.to)],
              color: p.kind == PathKind.steps ? c.warn : c.good,
              strokeWidth: 5,
            ),
      ];

  Widget? _legend(BBColors c, DateTime time) {
    final lines = [
      if (_layers.contains(MapLayer.shade))
        WalkPlanner.sunAt(time).isUp
            ? 'Dark areas: estimated shade at '
                '${formatMinute(time.hour * 60 + time.minute)}'
            : 'Shade: the sun is down',
      if (_layers.contains(MapLayer.steps))
        'Amber: steps. Green: marked wheelchair accessible',
      if (_vegetation case final v? when _layers.contains(MapLayer.plants))
        'Greener is more plant life. Sentinel-2, '
            '${v.observed.month}/${v.observed.day}/${v.observed.year}',
    ];
    if (lines.isEmpty) return null;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      radius: BBTokens.r12,
      child:
          Text(lines.join('\n'), style: BBText.caption.copyWith(color: c.ink)),
    );
  }

  Widget _dot(Color color, IconData icon) => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
        child: Icon(icon, size: 14, color: color),
      );

  Widget _pin(BBAppState state, BBColors c, CsunVenue v) {
    final selected = v == _selected;
    final open = state.openNow(v).open;
    final prices = [
      if (_layers.contains(MapLayer.deals) ||
          _filters.contains(PlaceFilter.deals))
        for (final d in state.deals)
          if (d.store.venueId == v.id) d.price,
    ]..sort();
    final ink = selected ? Colors.white : (open ? c.link : c.muted);
    final price =
        prices.isEmpty ? null : '\$${prices.first.toStringAsFixed(2)}';
    final label = [
      v.name,
      open ? 'open' : 'closed',
      if (price != null) 'deals from $price',
    ].join(', ');
    return Stack(alignment: Alignment.center, children: [
      Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: SizedBox.square(
            dimension: VenuePins.size,
            child: InkResponse(
              onTap: () => _select(v),
              radius: 28,
              child: Center(
                child: Container(
                  width: selected ? 44 : 36,
                  height: selected ? 44 : 36,
                  decoration: BoxDecoration(
                    color: selected ? c.brand : c.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? Colors.white : ink, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 1)),
                    ],
                  ),
                  child: Icon(venueIcon(v.kind), size: 18, color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
      if (price != null)
        Positioned(
          bottom: 2,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: c.ink,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ExcludeSemantics(
                child: Text(price,
                    style: BBText.overline.copyWith(color: c.surface)),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _button(
          BBColors c, IconData icon, String label, VoidCallback onPressed) =>
      Material(
        color: c.surface,
        shape: CircleBorder(side: BorderSide(color: c.divider)),
        child: IconButton(
          tooltip: label,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: Icon(icon, size: 20, color: c.ink),
          onPressed: onPressed,
        ),
      );
}
