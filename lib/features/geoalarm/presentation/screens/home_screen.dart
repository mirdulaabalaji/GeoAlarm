import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_background_service/flutter_background_service.dart';

import 'package:geoalarm/core/services/location_service.dart';
import 'package:geoalarm/core/utils/distance_calculator.dart';
import 'package:geoalarm/core/services/background_service.dart';

import '../../../../core/services/alarm_service.dart';
import '../../../../core/services/notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LocationService _locationService = LocationService();
  final AlarmService _alarmService = AlarmService();
  final NotificationService _notificationService = NotificationService();

  final MapController _mapController = MapController();
  final TextEditingController searchController = TextEditingController();

  StreamSubscription<Position>? _positionStream;

  LatLng? destination;
  LatLng? currentPosition;

  List<LatLng> routePoints = [];

  bool alarmTriggered = false;
  String status = "Tap map or search location";

  final double radius = 0.02; // km

  @override
  void initState() {
    super.initState();
    _notificationService.init();
  }

  // ===============================
  // 🔄 SYNC DESTINATION TO BACKGROUND
  // ===============================
  void syncDestinationToBackground() {
    if (destination == null) return;

    final service = FlutterBackgroundService();

    service.invoke("setDestination", {
      "lat": destination!.latitude,
      "lon": destination!.longitude,
    });
  }

  // ===============================
  // 🔎 SEARCH (OpenStreetMap)
  // ===============================
  Future<void> searchPlace(String query) async {
    final url = Uri.parse(
        "https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1");

    final response = await http.get(url, headers: {
      "User-Agent": "geoalarm-app"
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);

        destination = LatLng(lat, lon);

        _mapController.move(destination!, 14);

        syncDestinationToBackground();

        setState(() {
          status = "📍 Found: $query";
          routePoints.clear();
        });
      } else {
        setState(() {
          status = "❌ Location not found";
        });
      }
    }
  }

  // ===============================
  // 🧭 ROUTE (OSRM)
  // ===============================
  Future<void> fetchRoute() async {
    if (currentPosition == null || destination == null) return;

    final url = Uri.parse(
        "https://router.project-osrm.org/route/v1/driving/"
        "${currentPosition!.longitude},${currentPosition!.latitude};"
        "${destination!.longitude},${destination!.latitude}"
        "?overview=full&geometries=geojson");

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final coords =
          data['routes'][0]['geometry']['coordinates'] as List;

      routePoints =
          coords.map((c) => LatLng(c[1], c[0])).toList();

      setState(() {});
    }
  }

  // ===============================
  // 🚀 SINGLE TRACKING (FG + BG)
  // ===============================
  void startTracking() async {
    if (destination == null) {
      setState(() {
        status = "⚠️ Select destination first";
      });
      return;
    }
    // 🔥 Start background tracking (THIS is the key change)
    await BackgroundServiceManager.startTracking(
      destination!.latitude,
      destination!.longitude,
    );

    // Keep foreground tracking for UI updates
    _positionStream?.cancel();

    _positionStream =
        _locationService.getLocationStream().listen((Position pos) {
      currentPosition = LatLng(pos.latitude, pos.longitude);

      double distance = calculateDistance(
        pos.latitude,
        pos.longitude,
        destination!.latitude,
        destination!.longitude,
      );

      fetchRoute();

      setState(() {
        status = "📏 Distance: ${distance.toStringAsFixed(2)} km";
      });

      if (distance <= radius) {
        triggerAlarm();
      }

      _mapController.move(currentPosition!, 15);
    });

    setState(() {
      status = "🚀 Tracking started (works in background)";
    });
  }

  void stopTracking() async {
    _positionStream?.cancel();

    await BackgroundServiceManager.stopTracking();

    setState(() {
      status = "⛔ Tracking stopped";
    });
  }

  // ===============================
  // 🔔 ALARM
  // ===============================
  void triggerAlarm() async {
    if (alarmTriggered) return;

    alarmTriggered = true;

    setState(() {
      status = "🚨 ARRIVED!";
    });

    await _alarmService.playAlarm();
    await _notificationService.showNotification();
  }

  void stopAlarm() async {
    await _alarmService.stopAlarm();

    setState(() {
      alarmTriggered = false;
      status = "⏹ Alarm stopped";
    });
  }

  // ===============================
  // 📍 MAP TAP
  // ===============================
  void onMapTap(TapPosition tapPosition, LatLng latLng) {
    destination = latLng;

    syncDestinationToBackground();

    setState(() {
      status = "📍 Destination set";
      routePoints.clear();
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    searchController.dispose();
    super.dispose();
  }

  // ===============================
  // 🎨 UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GeoAlarm')),
      body: Column(
        children: [
          // 🔎 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Search place",
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    searchPlace(searchController.text);
                  },
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),

          // 🗺️ MAP
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(26.8467, 80.9462),
                initialZoom: 13,
                onTap: onMapTap,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: 'com.example.geoalarm',
                ),

                if (routePoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        strokeWidth: 4,
                        color: Colors.blue,
                      ),
                    ],
                  ),

                if (destination != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: destination!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),

                if (currentPosition != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: currentPosition!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.green,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // 📊 CONTROLS
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Text(status),
                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: startTracking,
                  child: const Text("Start Tracking"),
                ),

                ElevatedButton(
                  onPressed: stopTracking,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  child: const Text("Stop Tracking"),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: stopAlarm,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red),
                  child: const Text("Stop Alarm"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}