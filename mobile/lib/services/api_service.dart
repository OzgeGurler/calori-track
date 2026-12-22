import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/admin_stats_model.dart';
import '../models/food_model.dart';
import '../models/meal_log_model.dart';
import '../models/user_model.dart';
import 'api_exception.dart';

class ApiService {
  String _baseUrl;
  String? _token;
  final http.Client _client;

  ApiService({String? baseUrl, http.Client? client})
      : _baseUrl = ApiConfig.normalize(baseUrl ?? ApiConfig.defaultBaseUrl),
        _client = client ?? http.Client();

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String url) {
    _baseUrl = ApiConfig.normalize(url);
  }

  void setToken(String? token) {
    _token = token;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$_baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers({bool jsonBody = true, bool auth = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (auth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(const Duration(seconds: 15));
      final bodyText = utf8.decode(response.bodyBytes);
      dynamic decoded;
      if (bodyText.isNotEmpty) {
        try {
          decoded = jsonDecode(bodyText);
        } catch (_) {
          decoded = bodyText;
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      throw ApiException(
        _extractErrorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Sunucu yanıt vermedi ($_baseUrl). Backend servisinin çalıştığını kontrol edin.',
      );
    } on http.ClientException {
      throw ApiException(
        'Sunucuya bağlanılamadı ($_baseUrl). FastAPI sunucusunun açık olduğundan emin olun.',
      );
    } catch (e) {
      throw ApiException('Bağlantı hatası: $e');
    }
  }

  String _extractErrorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map<String, dynamic> && first['msg'] is String) {
          return first['msg'] as String;
        }
      }
    }
    if (statusCode == 401) {
      return 'Oturum geçersiz veya süresi dolmuş. Lütfen tekrar giriş yapın.';
    }
    if (statusCode == 403) {
      return 'Bu işlem için yetkiniz bulunmuyor.';
    }
    if (statusCode == 404) {
      return 'İstenen kayıt bulunamadı.';
    }
    return 'Sunucu hatası oluştu (HTTP $statusCode).';
  }

  // --- SİSTEM ---

  Future<bool> checkHealth() async {
    final data = await _send(() => _client.get(_uri('/'), headers: _headers(jsonBody: false, auth: false)));
    return data is Map<String, dynamic> && data['status'] == 'ok';
  }

  // --- KİMLİK DOĞRULAMA (AUTH) ---

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await _send(
      () => _client.post(
        _uri('/auth/register'),
        headers: _headers(jsonBody: true, auth: false),
        body: jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
        }),
      ),
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _send(
      () => _client.post(
        _uri('/auth/login'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'username': email.trim(),
          'password': password,
        },
      ),
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<UserModel> getMe() async {
    final data = await _send(
      () => _client.get(_uri('/auth/me'), headers: _headers(jsonBody: false)),
    );
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _send(
      () => _client.put(
        _uri('/auth/change-password'),
        headers: _headers(),
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      ),
    );
  }

  // --- KULLANICI PROFİL VE GÜNLÜK ÖZET ---

  Future<ProfileUpdateResult> updateProfile(ProfileUpdatePayload payload) async {
    final data = await _send(
      () => _client.put(
        _uri('/users/me/profile'),
        headers: _headers(),
        body: jsonEncode(payload.toJson()),
      ),
    );
    return ProfileUpdateResult.fromJson(data as Map<String, dynamic>);
  }

  Future<DashboardData> getDashboard({DateTime? date}) async {
    final query = <String, String>{};
    if (date != null) {
      query['log_date'] = _formatDate(date);
    }
    final data = await _send(
      () => _client.get(
        _uri('/users/me/dashboard', query),
        headers: _headers(jsonBody: false),
      ),
    );
    return DashboardData.fromJson(data as Map<String, dynamic>);
  }

  // --- BESİNLER VE ÖĞÜNLER ---

  Future<List<FoodModel>> searchFoods({
    String? query,
    bool includeExternal = true,
  }) async {
    final params = <String, String>{
      'include_external': includeExternal.toString(),
    };
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    final data = await _send(
      () => _client.get(
        _uri('/foods', params),
        headers: _headers(jsonBody: false),
      ),
    );
    final list = data as List<dynamic>;
    return list
        .map((e) => FoodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FoodModel> getFoodByBarcode(String barcode) async {
    final clean = Uri.encodeComponent(barcode.trim());
    final data = await _send(
      () => _client.get(
        _uri('/foods/barcode/$clean'),
        headers: _headers(jsonBody: false),
      ),
    );
    return FoodModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> addMealLog({
    required int foodId,
    required String mealType,
    required int consumedGrams,
    DateTime? logDate,
  }) async {
    final body = <String, dynamic>{
      'food_id': foodId,
      'meal_type': mealType,
      'consumed_grams': consumedGrams,
    };
    if (logDate != null) {
      body['log_date'] = _formatDate(logDate);
    }
    await _send(
      () => _client.post(
        _uri('/meals'),
        headers: _headers(),
        body: jsonEncode(body),
      ),
    );
  }

  Future<void> deleteMealLog(int logId) async {
    await _send(
      () => _client.delete(
        _uri('/meals/$logId'),
        headers: _headers(jsonBody: false),
      ),
    );
  }

  // --- ADMIN İŞLEMLERİ ---

  Future<AdminStats> getAdminStats() async {
    final data = await _send(
      () => _client.get(
        _uri('/admin/stats'),
        headers: _headers(jsonBody: false),
      ),
    );
    return AdminStats.fromJson(data as Map<String, dynamic>);
  }

  Future<List<UserModel>> listAdminUsers() async {
    final data = await _send(
      () => _client.get(
        _uri('/admin/users'),
        headers: _headers(jsonBody: false),
      ),
    );
    final list = data as List<dynamic>;
    return list
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserModel> updateUserRole({
    required int userId,
    required String role,
  }) async {
    final data = await _send(
      () => _client.patch(
        _uri('/admin/users/$userId/role'),
        headers: _headers(),
        body: jsonEncode({'role': role}),
      ),
    );
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<FoodModel>> listAdminFoods({
    bool? verified,
    String? source,
    String? query,
  }) async {
    final params = <String, String>{};
    if (verified != null) {
      params['verified'] = verified.toString();
    }
    if (source != null && source.isNotEmpty) {
      params['source'] = source;
    }
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    final data = await _send(
      () => _client.get(
        _uri('/admin/foods', params),
        headers: _headers(jsonBody: false),
      ),
    );
    final list = data as List<dynamic>;
    return list
        .map((e) => FoodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FoodModel> updateAdminFood({
    required int foodId,
    required FoodUpdatePayload payload,
  }) async {
    final data = await _send(
      () => _client.patch(
        _uri('/admin/foods/$foodId'),
        headers: _headers(),
        body: jsonEncode(payload.toJson()),
      ),
    );
    return FoodModel.fromJson(data as Map<String, dynamic>);
  }

  Future<FoodModel> verifyAdminFood(int foodId) async {
    final data = await _send(
      () => _client.patch(
        _uri('/admin/foods/$foodId/verify'),
        headers: _headers(jsonBody: false),
      ),
    );
    return FoodModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteAdminFood(int foodId) async {
    await _send(
      () => _client.delete(
        _uri('/admin/foods/$foodId'),
        headers: _headers(jsonBody: false),
      ),
    );
  }

  Future<UserModel> createAdminUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final data = await _send(
      () => _client.post(
        _uri('/admin/users'),
        headers: _headers(),
        body: jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
          'role': role,
        }),
      ),
    );
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteAdminUser(int userId) async {
    await _send(
      () => _client.delete(
        _uri('/admin/users/$userId'),
        headers: _headers(jsonBody: false),
      ),
    );
  }

  Future<FoodModel> createAdminFood(FoodCreatePayload payload) async {
    final data = await _send(
      () => _client.post(
        _uri('/admin/foods'),
        headers: _headers(),
        body: jsonEncode(payload.toJson()),
      ),
    );
    return FoodModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> resetUserPasswordByAdmin({
    required int userId,
    required String newPassword,
  }) async {
    await _send(
      () => _client.patch(
        _uri('/admin/users/$userId/password'),
        headers: _headers(),
        body: jsonEncode({'new_password': newPassword}),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
