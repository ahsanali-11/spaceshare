import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Reusable OpenStreetMap widget used across Explore, Details, and Listing Picker.
class SpaceMap extends StatelessWidget {
  const SpaceMap({
    super.key,
    required this.center,
    required this.markers,
    this.zoom = 13,
    this.controller,
    this.onTap,
  });

  final LatLng center;
  final List<Marker> markers;
  final double zoom;
  final MapController? controller;
  final void Function(LatLng point)? onTap;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        onTap: onTap == null ? null : (_, point) => onTap!(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ahsan.spaceshare',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }
}
