import 'dart:convert';
import 'package:http/http.dart' as http;

class SearchService {
  Future<List<dynamic>> searchPlaces(String query) async {
    if (query.isEmpty) return [];

    final url = Uri.parse(
        "https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5");

    final response = await http.get(
      url,
      headers: {
        'User-Agent': 'geoalarm-app' // REQUIRED for Nominatim
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to load places");
    }
  }
}