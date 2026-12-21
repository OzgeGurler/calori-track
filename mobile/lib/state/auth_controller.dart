import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_config.dart';
import '../models/user_model.dart';
import '../services/api_exception.dart';
import '../services/api_service.dart';

class AuthController extends ChangeNotifier {
  static const _tokenKey = 'caloritrack_access_token';
  static const _baseUrlKey = 'caloritrack_api_base_url';

  final ApiService api;

  UserModel? _currentUser;
  bool _isInitializing = true;
  bool _isBusy = false;

  AuthController({ApiService? apiService}) : api = apiService ?? ApiService();

  UserModel? get currentUser => _currentUser;
  bool get isInitializing => _isInitializing;
  bool get isBusy => _isBusy;
  bool get isAuthenticated => _currentUser != null && api.token != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  String get baseUrl => api.baseUrl;

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_baseUrlKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        api.setBaseUrl(savedUrl);
      }

      final savedToken = prefs.getString(_tokenKey);
      if (savedToken != null && savedToken.isNotEmpty) {
        api.setToken(savedToken);
        try {
          _currentUser = await api.getMe();
        } on ApiException {
          await _clearStoredToken();
          api.setToken(null);
          _currentUser = null;
        }
      }
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> updateBaseUrl(String newUrl) async {
    final normalized = ApiConfig.normalize(newUrl);
    if (normalized.isEmpty) return;
    api.setBaseUrl(normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, normalized);
    notifyListeners();
  }

  Future<void> resetBaseUrl() async {
    api.setBaseUrl(ApiConfig.defaultBaseUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    notifyListeners();
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final session = await api.login(email: email, password: password);
      api.setToken(session.accessToken);
      _currentUser = session.user;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, session.accessToken);
      return session.user;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final session = await api.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      api.setToken(session.accessToken);
      _currentUser = session.user;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, session.accessToken);
      return session.user;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentUser() async {
    if (api.token == null) return;
    try {
      _currentUser = await api.getMe();
      notifyListeners();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await logout();
      }
    }
  }

  void applyProfileUpdate(
    ProfileUpdateResult result, {
    ProfileUpdatePayload? payload,
  }) {
    final user = _currentUser;
    if (user == null) return;
    _currentUser = user.copyWith(
      gender: payload?.gender,
      age: payload?.age,
      heightCm: payload?.heightCm,
      weightKg: payload?.weightKg,
      activityLevel: payload?.activityLevel,
      goalType: payload?.goalType,
      bmi: result.bmi,
      targetCalories: result.targetCalories,
      targetProtein: result.targetProtein,
      targetCarbs: result.targetCarbs,
      targetFat: result.targetFat,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    api.setToken(null);
    _currentUser = null;
    await _clearStoredToken();
    notifyListeners();
  }

  Future<void> _clearStoredToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
