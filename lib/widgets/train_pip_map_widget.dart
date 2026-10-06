import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/live_status.dart';
import '../services/station_geo_service.dart';
import '../theme/app_theme.dart';

class TrainPipMapWidget extends StatefulWidget {
  final LiveStatus liveStatus;
  final String statusText;

  const TrainPipMapWidget({
    Key? key,
    required this.liveStatus,
    required this.statusText,
  }) : super(key: key);

  @override
  State<TrainPipMapWidget> createState() => _TrainPipMapWidgetState();
}

class _TrainPipMapWidgetState extends State<TrainPipMapWidget> {
  Map<String, LatLng> _stationCoords = {};
  List<LatLng> _routePoints = [];
  LatLng? _trainLocation;
  RouteStation? _nextStation;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMapData();
  }

  @override
  void didUpdateWidget(TrainPipMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveStatus.lastUpdate != widget.liveStatus.lastUpdate || 
        oldWidget.liveStatus.currentLocation.stationCode != widget.liveStatus.currentLocation.stationCode) {
      _loadMapData();
    }
  }

  Future<void> _loadMapData() async {
    final route = widget.liveStatus.route;
    if (route.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    // Get all unique station codes
    final codes = route.map((e) => e.stationCode).toSet().toList();
    final rawCoords = await StationGeoService.instance.lookupAll(codes);
    
    final Map<String, LatLng> coords = {};
    for (final entry in rawCoords.entries) {
      coords[entry.key] = LatLng(entry.value.$1, entry.value.$2);
    }

    // Build route points
    final points = <LatLng>[];
    for (final st in route) {
      if (coords.containsKey(st.stationCode)) {
        points.add(coords[st.stationCode]!);
      }
    }

    // Determine train location
    LatLng? trainLoc;
    RouteStation? nextSt;
    
    final currentSeq = widget.liveStatus.currentLocation.sequence;
    final progress = widget.liveStatus.currentLocation.segmentProgress;
    
    final currentIndex = route.indexWhere((r) => r.sequence == currentSeq);
    
    if (currentIndex != -1) {
      final currentStation = route[currentIndex];
      final currentStationCoord = coords[currentStation.stationCode];
      
      if (progress > 0 && currentIndex + 1 < route.length) {
        final nextStation = route[currentIndex + 1];
        final nextStationCoord = coords[nextStation.stationCode];
        
        nextSt = nextStation;

        if (currentStationCoord != null && nextStationCoord != null) {
          // Interpolate
          final lat = currentStationCoord.latitude + (nextStationCoord.latitude - currentStationCoord.latitude) * progress;
          final lng = currentStationCoord.longitude + (nextStationCoord.longitude - currentStationCoord.longitude) * progress;
          trainLoc = LatLng(lat, lng);
        } else {
          trainLoc = currentStationCoord ?? nextStationCoord;
        }
      } else {
        trainLoc = currentStationCoord;
        if (currentIndex + 1 < route.length) {
           nextSt = route[currentIndex + 1];
        }
      }
    }

    if (mounted) {
      setState(() {
        _stationCoords = coords;
        _routePoints = points;
        _trainLocation = trainLoc;
        _nextStation = nextSt;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_routePoints.isEmpty || _trainLocation == null) {
      // Fallback if no geodata is available
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.liveStatus.trainNumber,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 8),
              Text(
                widget.statusText,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _trainLocation!,
              initialZoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.dtsolution.raiilsaathi',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _routePoints,
                    strokeWidth: 4.0,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _trainLocation!,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.statusWaitlist,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                      ),
                      child: const Icon(Icons.train, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          // Floating overlay card for PiP
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.liveStatus.trainNumber,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                      if (_nextStation != null)
                        Text(
                          'eta_n'.tr(args: [_nextStation!.actualArrival ?? _nextStation!.scheduledArrival ?? '--:--']),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.statusText,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_nextStation != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'pip_next'.tr(args: [_nextStation!.stationName]),
                      style: TextStyle(fontSize: 11, color: AppTheme.mutedColor(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ]
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
