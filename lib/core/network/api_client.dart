class ApiClient {
  Future<Map<String, dynamic>> get(String endpoint) async {
    // Simulating network response latency
    await Future.delayed(const Duration(milliseconds: 200));
    return {'status': 'success', 'data': {}};
  }

  Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> body) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return {'status': 'success', 'data': body};
  }
}
