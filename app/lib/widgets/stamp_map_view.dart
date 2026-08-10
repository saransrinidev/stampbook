import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/stamp.dart';
import '../theme/palette.dart';

class StampMapView extends StatelessWidget {
  const StampMapView({
    super.key,
    required this.stamps,
    required this.isDark,
    required this.onStampTap,
  });

  final List<Stamp> stamps;
  final bool isDark;
  final ValueChanged<Stamp> onStampTap;

  List<Stamp> get _located =>
      stamps.where((s) => s.latitude != null && s.longitude != null).toList();

  @override
  Widget build(BuildContext context) {
    final located = _located;
    if (located.isEmpty) {
      return _MapEmptyState(isDark: isDark);
    }

    final bounds = LatLngBounds.fromPoints(
      located.map((s) => LatLng(s.latitude!, s.longitude!)).toList(),
    );

    return FlutterMap(
      options: MapOptions(
        initialCenter: bounds.center,
        initialZoom: 2,
        initialCameraFit: CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(48),
        ),
        backgroundColor: isDark ? Palette.surface : Palette.lightSurface,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.stampbook.app',
        ),
        MarkerLayer(
          markers: [
            for (var i = 0; i < located.length; i++)
              Marker(
                point: LatLng(located[i].latitude!, located[i].longitude!),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                child: GestureDetector(
                  onTap: () => onStampTap(located[i]),
                  child: _MarkerPin(
                    countryCode: located[i].countryCode ?? 'SB',
                    isFirst: i == 0,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MarkerPin extends StatelessWidget {
  const _MarkerPin({required this.countryCode, required this.isFirst});

  final String countryCode;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isFirst ? Palette.orange : Palette.surfaceLight,
            shape: BoxShape.circle,
            border: Border.all(
              color: isFirst ? Colors.white : Palette.orange,
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            countryCode.toUpperCase(),
            style: TextStyle(
              color: isFirst ? Colors.white : Palette.orange,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Positioned(
          top: 38,
          child: Transform.rotate(
            angle: 3.14159 / 4,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: isFirst ? Palette.orange : Palette.surfaceLight,
                border: Border.all(
                  color: isFirst ? Colors.white : Palette.orange,
                  width: 1.6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapEmptyState extends StatelessWidget {
  const _MapEmptyState({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;
    final surface = isDark ? Palette.surface : Palette.lightSurface;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: surface,
              shape: BoxShape.circle,
              border: Border.all(color: border),
            ),
            child: const Icon(Icons.map_outlined, color: Palette.orange, size: 40),
          ),
          const SizedBox(height: 24),
          Text(
            'NO LOCATIONS',
            style: TextStyle(
              color: foreground,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Stamps with coordinates will be shown here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
