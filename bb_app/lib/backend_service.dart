import 'dart:convert';
import 'package:http/http.dart' as http;

// BackendService class to handle communication with the backend REST API
// This class was added to provide a method fetchItems() that calls the /items endpoint
// It uses the special IP 10.0.2.2 to connect to the backend service running on the host machine from the Android emulator

class BackendService {
  static const String baseUrl = 'http://10.0.2.2:8080';
  //10.0.2.2:8080 is for android emulator use (change if yours is different but should be default)

  Future<List<String>> fetchItems() async {
    final response = await http.get(Uri.parse('\$baseUrl/items'));
    if (response.statusCode == 200) {
      List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((item) => item.toString()).toList();
    } else {
      throw Exception('Failed to load items');
    }
  }
}
