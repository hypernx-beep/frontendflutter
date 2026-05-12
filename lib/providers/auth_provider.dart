import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final _storage = const FlutterSecureStorage();
  
  bool _isAuthenticated = false;
  bool _isLoading = false;
  Map<String, dynamic>? _user;
  String _languageCode = 'hi';

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  Map<String, dynamic>? get user => _user;
  String get languageCode => _languageCode;

  Future<void> checkAuth() async {
    final token = await _storage.read(key: 'userToken');
    final lang = await _storage.read(key: 'languageCode');
    if (lang != null) _languageCode = lang;
    
    if (token != null) {
      _isAuthenticated = true;
      // Optionally fetch profile
      try {
        _user = await _apiService.getProfile();
      } catch (e) {
        _isAuthenticated = false;
        await _storage.delete(key: 'userToken');
      }
    } else {
      _isAuthenticated = false;
    }
    notifyListeners();
  }

  Future<bool> login(String mobile, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.login(mobile, password);
      _user = response;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signup(Map<String, dynamic> userData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.register(userData);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyOTP(String mobile, String otp) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.verifyOTP(mobile, otp);
      _user = response;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithFirebase(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.firebaseAuth(data);
      _user = response;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Firebase Login Error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateShopDetails(Map<String, dynamic> details) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.updateProfile(details);
      _user = response; // Update local user data
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error updating shop details: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _isAuthenticated = false;
    _user = null;
    notifyListeners();
  }

  void setLanguage(String code) {
    _languageCode = code;
    _storage.write(key: 'languageCode', value: code);
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.deleteAccountOnly(); 
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error deleting account: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
