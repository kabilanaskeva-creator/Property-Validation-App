import 'api_client.dart';

class ApiService {
  final ApiClient _client;

  ApiService({ApiClient? client}) : _client = client ?? ApiClient();

  ApiClient get client => _client;

  Future<Map<String, dynamic>> fetchDashboard() async {
    return _client.get('/dashboard');
  }

  Future<Map<String, dynamic>> fetchTasks() async {
    return _client.get('/tasks');
  }

  Future<Map<String, dynamic>> fetchClaims() async {
    return _client.get('/claims');
  }

  Future<Map<String, dynamic>> fetchAlerts() async {
    return _client.get('/alerts');
  }
}
