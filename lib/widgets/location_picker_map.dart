// Tujuan: Menyediakan widget peta OpenStreetMap untuk memilih titik booking dan memicu aksi ambil lokasi GPS saat ini dengan tampilan yang ramah mobile.
// Caller: BookingOrderScreen.
// Dependensi: flutter_map, latlong2, AppTheme.
// Main Functions: LocationPickerMap.build, _LocationPickerMapState.didUpdateWidget.
// Side Effects: Mengirim koordinat hasil tap peta ke caller dan memicu callback permintaan lokasi saat ini.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

class LocationPickerMap extends StatefulWidget {
  const LocationPickerMap({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onLocationPicked,
    required this.onUseCurrentLocation,
    required this.requestingLocation,
  });

  final double? latitude;
  final double? longitude;
  final ValueChanged<LatLng> onLocationPicked;
  final VoidCallback onUseCurrentLocation;
  final bool requestingLocation;

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  static const LatLng _defaultCenter = LatLng(-6.175392, 106.827153);

  final MapController _mapController = MapController();

  LatLng get _currentPoint {
    final lat = widget.latitude;
    final lng = widget.longitude;
    if (lat == null || lng == null) {
      return _defaultCenter;
    }
    return LatLng(lat, lng);
  }

  bool get _hasSelection => widget.latitude != null && widget.longitude != null;

  @override
  void didUpdateWidget(covariant LocationPickerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude;
    if (changed && _hasSelection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _mapController.move(_currentPoint, 16);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final markerPoint = _hasSelection ? _currentPoint : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 260,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPoint,
                    initialZoom: _hasSelection ? 15.5 : 10.5,
                    onTap: (_, point) => widget.onLocationPicked(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.access_ability',
                    ),
                    if (markerPoint != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: markerPoint,
                            width: 44,
                            height: 44,
                            child: const _MapPin(),
                          ),
                        ],
                      ),
                    RichAttributionWidget(
                      attributions: const [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                if (!_hasSelection)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        'Ketuk peta untuk memilih titik booking.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: widget.requestingLocation
                ? null
                : widget.onUseCurrentLocation,
            icon: Icon(
              widget.requestingLocation
                  ? Icons.sync_rounded
                  : Icons.my_location_rounded,
            ),
            label: Text(
              widget.requestingLocation
                  ? 'Mengambil lokasi saat ini...'
                  : 'Gunakan lokasi saat ini',
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppTheme.brand,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.location_on_rounded,
          size: 16,
          color: Colors.white,
        ),
      ),
    );
  }
}
