import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  // Android emulator -> 10.0.2.2, local desktop -> localhost.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  String? _token;
  Map<String, dynamic>? _loggedInUser;

  String? get token => _token;
  Map<String, dynamic>? get loggedInUser => _loggedInUser;
  bool get isAuthenticated => _token != null;

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/api/auth/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Login failed');
    }

    _token = data['token'] as String?;
    _loggedInUser = data['user'] as Map<String, dynamic>?;
    return data;
  }

  Future<Map<String, dynamic>> fetchDashboardStats() async {
    return _get('/api/households/dashboard/stats');
  }

  Future<Map<String, dynamic>> fetchHouseholds() async {
    return _get('/api/households');
  }

  Future<Map<String, dynamic>> createHousehold(Map<String, dynamic> payload) async {
    return _post('/api/households', payload);
  }

  Future<Map<String, dynamic>> addMember({
    required String householdMongoId,
    required Map<String, dynamic> payload,
  }) async {
    return _post('/api/households/$householdMongoId/members', payload);
  }

  Future<void> deleteHousehold(String householdMongoId) async {
    await _delete('/api/households/$householdMongoId');
  }

  Future<Map<String, dynamic>> fetchSyncStatus() async {
    return _get('/api/sync/status');
  }

  Future<Map<String, dynamic>> runSync() async {
    return _post('/api/sync/run', {});
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    return _get('/api/profile');
  }

  /// No authentication required.
  Future<Map<String, dynamic>> forgotPassword({required String email}) async {
    return _postPublic('/api/auth/forgot-password', {'email': email.trim()});
  }

  /// No authentication required.
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    return _postPublic('/api/auth/reset-password', {
      'email': email.trim(),
      'token': token.trim(),
      'newPassword': newPassword,
    });
  }

  Future<Map<String, dynamic>> fetchHousehold(String householdMongoId) async {
    return _get('/api/households/$householdMongoId');
  }

  Future<Map<String, dynamic>> updateHousehold(
    String householdMongoId,
    Map<String, dynamic> payload,
  ) async {
    return _patch('/api/households/$householdMongoId', payload);
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await http.get(Uri.parse('$baseUrl$path'), headers: _authHeaders());
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> payload) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: _authHeaders(),
      body: jsonEncode(payload),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _postPublic(String path, Map<String, dynamic> payload) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> payload) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: _authHeaders(),
      body: jsonEncode(payload),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<void> _delete(String path) async {
    final response = await http.delete(Uri.parse('$baseUrl$path'), headers: _authHeaders());
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Delete failed');
    }
  }

  Map<String, String> _authHeaders() {
    final headers = {'Content-Type': 'application/json'};
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Map<String, dynamic> _parseJson(http.Response response) {
    if (response.body.trim().isEmpty) return {};
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }
}
