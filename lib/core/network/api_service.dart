import '../constants/api_constants.dart';
import 'api_client.dart';

class ApiService {
  final ApiClient _client;

  ApiService({ApiClient? client}) : _client = client ?? ApiClient.instance;

  ApiClient get client => _client;

  Future<Map<String, dynamic>> fetchWorkspace() async {
    final data = await _client.get(ApiConstants.workspaceEndpoint);
    return data is Map<String, dynamic> ? data : const {};
  }

  Future<Map<String, dynamic>> fetchMyVisits({
    Map<String, String>? query,
  }) async {
    final data = await _client.get(
      ApiConstants.mySiteVisitsEndpoint,
      query: query,
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  Future<Map<String, dynamic>> fetchClaims({Map<String, String>? query}) async {
    final data = await _client.get(
      ApiConstants.expenseClaimsEndpoint,
      query: query,
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  Future<Map<String, dynamic>> fetchAlerts({Map<String, String>? query}) async {
    final data = await _client.get(
      ApiConstants.notificationsEndpoint,
      query: query,
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  Future<Map<String, dynamic>> fetchPropertyFileByAssignment(
    String assignmentId,
  ) async {
    final data = await _client.get(
      ApiConstants.assignmentFileEndpoint(assignmentId),
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lng) async {
    final data = await _client.get(
      ApiConstants.geoReverseEndpoint,
      query: {'lat': lat.toString(), 'lng': lng.toString()},
    );
    return data is Map<String, dynamic> ? data : const {};
  }
}
