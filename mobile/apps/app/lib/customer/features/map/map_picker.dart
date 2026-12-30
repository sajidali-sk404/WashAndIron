import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:l10n/l10n.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';

/// OpenStreetMap's own server is for development and light use. Set MAP_TILES
/// to a paid or self-hosted server for launch.
const _tiles = String.fromEnvironment(
  'MAP_TILES',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);

/// The map pictures. Tests replace them, so they need no internet.
final mapTilesProvider = Provider<Widget>(
  (_) => TileLayer(
    urlTemplate: _tiles,
    userAgentPackageName: 'com.washandiron.customer',
    maxZoom: 19,
  ),
);

/// Asks for permission the first time, then reads the position once.
final locatorProvider = Provider<Future<GeoPoint> Function()>(
  (_) => () async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const AppError('location_failed');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const AppError('location_failed');
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoPoint.rounded(p.latitude, p.longitude);
    } on AppError {
      rethrow;
    } on Object {
      throw const AppError('location_failed');
    }
  },
);

/// The pin stays in the middle and the map moves under it, so a finger never
/// hides the place. [onChanged] runs only after the person has chosen.
class MapPicker extends ConsumerStatefulWidget {
  const MapPicker({
    required this.zones,
    required this.onChanged,
    this.value,
    super.key,
  });
  final List<Zone> zones;
  final GeoPoint? value;
  final ValueChanged<GeoPoint> onChanged;
  @override
  ConsumerState<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends ConsumerState<MapPicker> {
  final _map = MapController();
  final _query = TextEditingController();
  late GeoPoint _centre =
      widget.value ??
      widget.zones.map((z) => z.centre).nonNulls.firstOrNull ??
      const GeoPoint(24.7136, 46.6753);
  List<Place>? _found;

  static LatLng _latLng(GeoPoint p) => LatLng(p.latitude, p.longitude);

  @override
  void dispose() {
    _map.dispose();
    _query.dispose();
    super.dispose();
  }

  void _choose(GeoPoint point) {
    _centre = point;
    widget.onChanged(point);
  }

  void _go(GeoPoint point) {
    _map.move(_latLng(point), 17);
    _choose(point);
  }

  // Asked once for each press: the search service does not allow a request for
  // every letter.
  Future<void> _search() async {
    final text = _query.text.trim();
    if (text.length < 2) return;
    FocusScope.of(context).unfocus();
    final found = await ref
        .read(customerRepositoryProvider)
        .searchPlaces(text, _centre, arabic: context.isArabic);
    if (mounted) setState(() => _found = found);
  }

  Future<void> _locate() async {
    final point = await ref.read(locatorProvider)();
    if (mounted) _go(point);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _query,
          maxLength: 120,
          textInputAction: TextInputAction.search,
          onChanged: (_) {
            if (_found != null) setState(() => _found = null);
          },
          decoration: InputDecoration(
            labelText: l.mapSearch,
            counterText: '',
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        ActionButton(label: l.search, outlined: true, onPressed: _search),
        if (_found case final found?)
          if (found.isEmpty)
            Text(l.mapNothing, style: context.text.bodyLarge)
          else
            for (final place in found)
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                onTap: () {
                  _go(place.point);
                  setState(() => _found = null);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.title, style: context.text.titleMedium),
                    if (place.subtitle.isNotEmpty)
                      Text(place.subtitle, style: context.text.bodySmall),
                  ],
                ),
              ),
        Semantics(
          label: l.mapLabel,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 300,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: _latLng(_centre),
                      initialZoom: widget.value == null ? 14 : 17,
                      maxZoom: 19,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onPositionChanged: (camera, byHand) {
                        if (!byHand) return;
                        _choose(
                          GeoPoint.rounded(
                            camera.center.latitude,
                            camera.center.longitude,
                          ),
                        );
                      },
                    ),
                    children: [
                      ref.watch(mapTilesProvider),
                      CircleLayer(
                        circles: [
                          for (final z in widget.zones)
                            if (z.centre case final centre?)
                              CircleMarker(
                                point: _latLng(centre),
                                radius: z.radiusMetres!.toDouble(),
                                useRadiusInMeter: true,
                                color: Brand.blue.withValues(alpha: 0.08),
                                borderColor: Brand.blue,
                                borderStrokeWidth: 2,
                              ),
                        ],
                      ),
                    ],
                  ),
                  const Center(
                    child: IgnorePointer(
                      // Lifted by half its height: its tip marks the place.
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 44),
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 48,
                          color: Brand.blue,
                        ),
                      ),
                    ),
                  ),
                  const PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    child: ColoredBox(
                      color: Color(0xE6FFFFFF),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '© OpenStreetMap',
                          textDirection: TextDirection.ltr,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(fontSize: 11, color: Brand.navy),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(l.mapDrag, style: context.text.bodyLarge),
        ActionButton(
          label: l.myLocation,
          outlined: true,
          icon: Icons.my_location_rounded,
          onPressed: _locate,
        ),
      ],
    );
  }
}
