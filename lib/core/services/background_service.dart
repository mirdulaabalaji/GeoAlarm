import 'dart:async';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../utils/distance_calculator.dart';
import 'alarm_service.dart';
import 'notification_service.dart';

LatLng? destination;
bool alarmTriggered = false;

class BackgroundServiceManager {
  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        autoStartOnBoot: false,
      ),
      iosConfiguration: IosConfiguration(),
    );
  }

  static Future<void> startTracking(
      double lat,
      double lon,
      ) async {
    destination = LatLng(lat, lon);

    final service = FlutterBackgroundService();
    await service.startService();
  }

  static Future<void> stopTracking() async {
    final service = FlutterBackgroundService();
    service.invoke("stopService");
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  final alarmService = AlarmService();
  final notificationService = NotificationService();

  notificationService.init();

  StreamSubscription<Position>? positionStream;

  positionStream = Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    ),
  ).listen((Position position) async {
    if (destination == null) return;

    final distance = calculateDistance(
      position.latitude,
      position.longitude,
      destination!.latitude,
      destination!.longitude,
    );

    print("BACKGROUND DISTANCE: $distance km");

    if (distance <= 0.2 && !alarmTriggered) {
      alarmTriggered = true;

      await alarmService.playAlarm();
      await notificationService.showNotification();
    }
  });

  service.on("stopService").listen((event) {
    positionStream?.cancel();
    service.stopSelf();
  });
}