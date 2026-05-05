import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  static const String _defaultBaseUrl = 'http://10.0.2.2:5000';

  // Android emulator -> 10.0.2.2, local desktop/adb-reverse -> 127.0.0.1.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );

  String? _token;
  Map<String, dynamic>? _loggedInUser;
  Database? _db;
  bool _sessionLoaded = false;

  String? get token => _token;
  Map<String, dynamic>? get loggedInUser => _loggedInUser;
  bool get isAuthenticated => _token != null;

  Future<void> _ensureDb() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'census_offline.db'),
      password: 'census_super_secret_encryption_key_2026', // Phase 1: Local DB Encryption
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE kv (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE users (
            email TEXT PRIMARY KEY,
            fullName TEXT NOT NULL,
            role TEXT,
            employeeId TEXT,
            password TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE households (
            id TEXT PRIMARY KEY,
            householdId TEXT NOT NULL,
            villageArea TEXT,
            gpsLocation TEXT,
            familySize INTEGER,
            waterSource TEXT,
            electricityAvailability TEXT,
            housingType TEXT,
            membersCount INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL,
            version INTEGER NOT NULL DEFAULT 1,
            isDraft INTEGER NOT NULL DEFAULT 0,
            updatedAt INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE households ADD COLUMN version INTEGER NOT NULL DEFAULT 1');
          await db.execute('ALTER TABLE households ADD COLUMN isDraft INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
  }

  Future<void> _ensureSessionLoaded() async {
    if (_sessionLoaded) return;
    await _ensureDb();
    final db = _db!;
    final rows = await db.query('kv', where: 'key = ?', whereArgs: ['session']);
    if (rows.isNotEmpty) {
      final payload = jsonDecode(rows.first['value']! as String) as Map<String, dynamic>;
      _token = payload['token'] as String?;
      final user = payload['user'];
      if (user is Map<String, dynamic>) {
        _loggedInUser = user;
      } else if (user is Map) {
        _loggedInUser = Map<String, dynamic>.from(user);
      }
    }
    _sessionLoaded = true;
  }

  Future<void> _saveSession({
    required String? token,
    required Map<String, dynamic>? user,
  }) async {
    await _ensureDb();
    final db = _db!;
    _token = token;
    _loggedInUser = user;
    final value = jsonEncode({
      'token': token,
      'user': user,
    });
    await db.insert(
      'kv',
      {'key': 'session', 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (user != null && user['email'] != null) {
      await db.insert(
        'users',
        {
          'email': user['email'].toString().toLowerCase(),
          'fullName': (user['fullName'] ?? '').toString(),
          'role': (user['role'] ?? 'Field Enumerator').toString(),
          'employeeId': (user['employeeId'] ?? '').toString(),
          'password': '',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> _upsertLocalUser({
    required String email,
    required String fullName,
    required String employeeId,
    required String role,
    required String password,
  }) async {
    await _ensureDb();
    await _db!.insert(
      'users',
      {
        'email': email.toLowerCase(),
        'fullName': fullName,
        'employeeId': employeeId,
        'role': role,
        'password': password,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    await _ensureSessionLoaded();
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final data = await _postPublic('/api/auth/login', {
        'email': normalizedEmail,
        'password': password,
      });
      final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      await _saveSession(token: data['token'] as String?, user: user);
      await _upsertLocalUser(
        email: normalizedEmail,
        fullName: (user['fullName'] ?? 'User').toString(),
        employeeId: (user['employeeId'] ?? '').toString(),
        role: (user['role'] ?? 'Field Enumerator').toString(),
        password: password,
      );
      return data;
    } catch (_) {
      final users = await _db!.query(
        'users',
        where: 'email = ? AND password = ?',
        whereArgs: [normalizedEmail, password],
      );
      if (users.isEmpty) {
        rethrow;
      }
      final row = users.first;
      final user = <String, dynamic>{
        'email': row['email'],
        'fullName': row['fullName'],
        'employeeId': row['employeeId'],
        'role': row['role'],
      };
      final data = {
        'token': 'offline-token',
        'user': user,
      };
      await _saveSession(token: 'offline-token', user: user);
      return data;
    }
  }

  /// No authentication required.
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String employeeId,
    required String email,
    required String password,
  }) async {
    await _ensureSessionLoaded();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedFullName = fullName.trim();
    final normalizedEmployeeId = employeeId.trim();
    try {
      final data = await _postPublic('/api/auth/register', {
        'fullName': normalizedFullName,
        'employeeId': normalizedEmployeeId,
        'email': normalizedEmail,
        'password': password,
      });
      final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      await _saveSession(token: data['token'] as String?, user: user);
      await _upsertLocalUser(
        email: normalizedEmail,
        fullName: normalizedFullName,
        employeeId: normalizedEmployeeId,
        role: (user['role'] ?? 'Field Enumerator').toString(),
        password: password,
      );
      return data;
    } catch (_) {
      final existing = await _db!.query('users', where: 'email = ?', whereArgs: [normalizedEmail]);
      if (existing.isNotEmpty) {
        throw Exception('Email is already registered');
      }
      await _upsertLocalUser(
        email: normalizedEmail,
        fullName: normalizedFullName,
        employeeId: normalizedEmployeeId,
        role: 'Field Enumerator',
        password: password,
      );
      final user = <String, dynamic>{
        'email': normalizedEmail,
        'fullName': normalizedFullName,
        'employeeId': normalizedEmployeeId,
        'role': 'Field Enumerator',
      };
      await _saveSession(token: 'offline-token', user: user);
      return {'token': 'offline-token', 'user': user};
    }
  }

  Future<Map<String, dynamic>> fetchDashboardStats() async {
    await _ensureSessionLoaded();
    try {
      return await _get('/api/households/dashboard/stats');
    } catch (_) {
      final records = await _db!.query('households');
      final pending = records.where((row) => (row['status'] ?? 'pending') != 'synced').length;
      return {
        'totalHouseholds': records.length,
        'pendingSync': pending,
        'assignedArea': _loggedInUser?['assignedDistrict'] ?? 'Offline Area',
      };
    }
  }

  Future<Map<String, dynamic>> fetchHouseholds() async {
    await _ensureSessionLoaded();
    try {
      final data = await _get('/api/households');
      final records = (data['records'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cacheHouseholds(records);
      return data;
    } catch (_) {
      final rows = await _db!.query('households', orderBy: 'updatedAt DESC');
      return {
        'records': rows.map(_householdRowToRecord).toList(),
      };
    }
  }

  Future<Map<String, dynamic>> createHousehold(Map<String, dynamic> payload) async {
    await _ensureSessionLoaded();
    try {
      final data = await _post('/api/households', payload);
      await _upsertHouseholdFromPayload(
        id: (data['_id'] ?? data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString()).toString(),
        payload: payload,
        status: (data['status'] ?? 'synced').toString(),
      );
      return data;
    } catch (_) {
      final id = 'local-${DateTime.now().millisecondsSinceEpoch}';
      await _upsertHouseholdFromPayload(id: id, payload: payload, status: 'pending');
      return {'_id': id, 'id': id, ...payload, 'status': 'pending'};
    }
  }

  Future<Map<String, dynamic>> addMember({
    required String householdMongoId,
    required Map<String, dynamic> payload,
  }) async {
    await _ensureSessionLoaded();
    try {
      return await _post('/api/households/$householdMongoId/members', payload);
    } catch (_) {
      final rows = await _db!.query('households', where: 'id = ?', whereArgs: [householdMongoId], limit: 1);
      if (rows.isNotEmpty) {
        final current = int.tryParse((rows.first['membersCount'] ?? 0).toString()) ?? 0;
        await _db!.update(
          'households',
          {
            'membersCount': current + 1,
            'status': 'pending',
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [householdMongoId],
        );
      }
      return {'ok': true, 'offline': true};
    }
  }

  Future<void> deleteHousehold(String householdMongoId) async {
    await _ensureSessionLoaded();
    try {
      await _delete('/api/households/$householdMongoId');
    } catch (_) {
      // keep going with local delete
    }
    await _db!.delete('households', where: 'id = ?', whereArgs: [householdMongoId]);
  }

  Future<Map<String, dynamic>> fetchSyncStatus() async {
    await _ensureSessionLoaded();
    try {
      return await _get('/api/sync/status');
    } catch (_) {
      final rows = await _db!.query('households');
      final pending = rows.where((row) => (row['status'] ?? 'pending') != 'synced').length;
      final totalSynced = rows.length - pending;
      return {
        'connectionStatus': 'Offline',
        'pendingRecords': pending,
        'totalSynced': totalSynced < 0 ? 0 : totalSynced,
        'serverStatus': 'Unavailable',
        'lastSync': '-',
      };
    }
  }

  Future<Map<String, dynamic>> runSync() async {
    return syncStatic();
  }

  static Future<Map<String, dynamic>> syncStatic() async {
    final instance = ApiService.instance;
    await instance._ensureSessionLoaded();

    if (!instance.isAuthenticated) {
      return {'message': 'Not authenticated', 'syncedCount': 0};
    }

    // 1. Get all pending households (non-synced and not drafts)
    await instance._ensureDb();
    final db = instance._db!;
    final rows = await db.query(
      'households',
      where: 'status != ? AND isDraft = ?',
      whereArgs: ['synced', 0],
    );

    if (rows.isEmpty) {
      return {'message': 'No pending records to sync', 'syncedCount': 0};
    }

    // 2. Prepare payload
    final householdsToSync = rows.map((row) {
      final data = instance._householdRowToRecord(row);
      return {
        ...data,
        'version': row['version'] ?? 1,
      };
    }).toList();

    // 3. Send to server
    try {
      final response = await instance._post('/api/sync/run', {'households': householdsToSync});

      // 4. Update local status to synced on success
      final batch = db.batch();
      for (final row in rows) {
        batch.update(
          'households',
          {'status': 'synced', 'updatedAt': DateTime.now().millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
      await batch.commit(noResult: true);

      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    await _ensureSessionLoaded();
    try {
      final data = await _get('/api/profile');
      final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      await _saveSession(token: _token, user: user);
      return data;
    } catch (_) {
      final rows = await _db!.query('households');
      final pending = rows.where((row) => (row['status'] ?? 'pending') != 'synced').length;
      final user = _loggedInUser ?? <String, dynamic>{};
      final total = rows.length;
      final synced = total - pending;
      final rate = total == 0 ? 0 : ((synced / total) * 100).round();
      return {
        'user': {
          ...user,
          'phone': user['phone'] ?? '-',
          'assignedDistrict': user['assignedDistrict'] ?? 'Offline District',
          'coverageArea': user['coverageArea'] ?? 'Offline Coverage Area',
        },
        'performance': {
          'householdsCollected': total,
          'completionRate': rate,
        },
      };
    }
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
    await _ensureSessionLoaded();
    try {
      return await _get('/api/households/$householdMongoId');
    } catch (_) {
      final rows = await _db!.query('households', where: 'id = ?', whereArgs: [householdMongoId], limit: 1);
      if (rows.isEmpty) {
        throw Exception('Household not found');
      }
      return _householdRowToRecord(rows.first);
    }
  }

  Future<Map<String, dynamic>> updateHousehold(
    String householdMongoId,
    Map<String, dynamic> payload,
  ) async {
    await _ensureSessionLoaded();
    try {
      final data = await _patch('/api/households/$householdMongoId', payload);
      await _upsertHouseholdFromPayload(id: householdMongoId, payload: payload, status: 'synced');
      return data;
    } catch (_) {
      await _upsertHouseholdFromPayload(id: householdMongoId, payload: payload, status: 'pending');
      return {'id': householdMongoId, ...payload, 'status': 'pending'};
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    await _ensureSessionLoaded();
    final response = await _sendWithBaseUrlFallback(
      path,
      (uri) => http.get(uri, headers: _authHeaders()),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> payload) async {
    await _ensureSessionLoaded();
    final response = await _sendWithBaseUrlFallback(
      path,
      (uri) => http.post(
        uri,
        headers: _authHeaders(),
        body: jsonEncode(payload),
      ),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _postPublic(String path, Map<String, dynamic> payload) async {
    await _ensureSessionLoaded();
    final response = await _sendWithBaseUrlFallback(
      path,
      (uri) => http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> payload) async {
    await _ensureSessionLoaded();
    final response = await _sendWithBaseUrlFallback(
      path,
      (uri) => http.patch(
        uri,
        headers: _authHeaders(),
        body: jsonEncode(payload),
      ),
    );
    final data = _parseJson(response);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<void> _delete(String path) async {
    await _ensureSessionLoaded();
    final response = await _sendWithBaseUrlFallback(
      path,
      (uri) => http.delete(uri, headers: _authHeaders()),
    );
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

  List<String> _candidateBaseUrls() {
    if (baseUrl != _defaultBaseUrl) return [baseUrl];
    return const [_defaultBaseUrl, 'http://127.0.0.1:5000'];
  }

  Future<http.Response> _sendWithBaseUrlFallback(
    String path,
    Future<http.Response> Function(Uri uri) request,
  ) async {
    Object? lastError;
    for (final candidate in _candidateBaseUrls()) {
      final uri = Uri.parse('$candidate$path');
      try {
        return await request(uri);
      } on http.ClientException catch (error) {
        lastError = error;
      }
    }
    if (lastError != null) {
      throw Exception('Unable to connect to backend. Please check server and device network.');
    }
    throw Exception('Request failed before reaching server');
  }

  Future<void> _cacheHouseholds(List<Map<String, dynamic>> records) async {
    await _ensureDb();
    final db = _db!;
    final batch = db.batch();
    for (final record in records) {
      final id = (record['id'] ?? record['_id'] ?? '').toString();
      if (id.isEmpty) continue;
      final membersCount = int.tryParse((record['membersCount'] ?? 0).toString()) ?? 0;
      batch.insert(
        'households',
        {
          'id': id,
          'householdId': (record['householdId'] ?? '').toString(),
          'villageArea': (record['villageArea'] ?? '').toString(),
          'gpsLocation': (record['gpsLocation'] ?? '').toString(),
          'familySize': int.tryParse((record['familySize'] ?? 0).toString()) ?? 0,
          'waterSource': (record['waterSource'] ?? '').toString(),
          'electricityAvailability': (record['electricityAvailability'] ?? '').toString(),
          'housingType': (record['housingType'] ?? '').toString(),
          'membersCount': membersCount,
          'status': (record['status'] ?? 'synced').toString(),
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> _upsertHouseholdFromPayload({
    required String id,
    required Map<String, dynamic> payload,
    required String status,
    bool isDraft = false,
  }) async {
    await _ensureDb();
    final existing = await _db!.query('households', where: 'id = ?', whereArgs: [id], limit: 1);
    
    int currentMembers = 0;
    int currentVersion = 1;
    
    if (existing.isNotEmpty) {
      currentMembers = int.tryParse((existing.first['membersCount'] ?? 0).toString()) ?? 0;
      currentVersion = int.tryParse((existing.first['version'] ?? 1).toString()) ?? 1;
      
      // If we are updating an existing record (not a draft), increment version
      if (!isDraft && status != 'synced') {
        currentVersion++;
      }
    }

    await _db!.insert(
      'households',
      {
        'id': id,
        'householdId': (payload['householdId'] ?? '').toString(),
        'villageArea': (payload['villageArea'] ?? '').toString(),
        'gpsLocation': (payload['gpsLocation'] ?? '').toString(),
        'familySize': int.tryParse((payload['familySize'] ?? 0).toString()) ?? 0,
        'waterSource': (payload['waterSource'] ?? '').toString(),
        'electricityAvailability': (payload['electricityAvailability'] ?? '').toString(),
        'housingType': (payload['housingType'] ?? '').toString(),
        'membersCount': currentMembers,
        'status': status,
        'version': currentVersion,
        'isDraft': isDraft ? 1 : 0,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveDraft(String id, Map<String, dynamic> payload) async {
    await _upsertHouseholdFromPayload(id: id, payload: payload, status: 'pending', isDraft: true);
  }

  Future<void> deleteDraft(String id) async {
    await _ensureDb();
    await _db!.delete('households', where: 'id = ? AND isDraft = ?', whereArgs: [id, 1]);
  }

  // --- Admin / Supervisor Methods ---

  Future<Map<String, dynamic>> fetchAdminStats() async {
    return _get('/api/admin/stats');
  }

  Future<List<Map<String, dynamic>>> fetchEnumerators() async {
    final data = await _get('/api/admin/enumerators');
    if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    if (data['data'] is List) {
      return List<Map<String, dynamic>>.from(data['data']);
    }
    // Backend returns the array directly or wrapped in 'data'
    return (data as List? ?? []).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> fetchMonitoring() async {
    return _get('/api/admin/monitoring');
  }

  Future<void> updateEnumeratorAssignment({
    required String userId,
    required String assignedDistrict,
    required String coverageArea,
  }) async {
    await _patch('/api/admin/assignment', {
      'userId': userId,
      'assignedDistrict': assignedDistrict,
      'coverageArea': coverageArea,
    });
  }

  Map<String, dynamic> _householdRowToRecord(Map<String, Object?> row) {
    return {
      'id': row['id'],
      '_id': row['id'],
      'householdId': row['householdId'],
      'villageArea': row['villageArea'],
      'gpsLocation': row['gpsLocation'],
      'familySize': row['familySize'],
      'waterSource': row['waterSource'],
      'electricityAvailability': row['electricityAvailability'],
      'housingType': row['housingType'],
      'membersCount': row['membersCount'] ?? 0,
      'status': row['status'] ?? 'pending',
      'version': row['version'] ?? 1,
      'isDraft': (row['isDraft'] ?? 0) == 1,
    };
  }
}
