import 'package:geolocator/geolocator.dart';

class LocationService {
  Stream<Position> getLocationStream() async* {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled');
    }

    // 🔹 Step 1: Check current permission
    LocationPermission permission = await Geolocator.checkPermission();

    // 🔹 Step 2: Request if denied
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // 🔹 Step 3: Handle permanent denial
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }

    // 🔹 Step 4 (NEW): Ensure BACKGROUND permission
    if (permission == LocationPermission.whileInUse) {
      // Request "Allow all the time"
      permission = await Geolocator.requestPermission();
    }

    // 🔹 Optional: force one fetch (helps initialize properly)
    await Geolocator.getCurrentPosition();

    // 🔹 Step 5: Start stream
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }
}