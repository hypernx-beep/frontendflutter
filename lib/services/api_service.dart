import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl = 'https://krishi-kendra.onrender.com/api';
  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {
      'Content-Type': 'application/json',
    },
  ));

  final _storage = const FlutterSecureStorage();

  ApiService() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'userToken');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) async {
        // Handle token expiration or other errors
        return handler.next(e);
      },
    ));
  }

  Dio get dio => _dio;

  // Auth Methods
  Future<Map<String, dynamic>> login(String mobile, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'mobile': mobile,
      'password': password,
    });
    if (response.data['token'] != null) {
      await _storage.write(key: 'userToken', value: response.data['token']);
      await _storage.write(key: 'userData', value: response.data.toString());
    }
    return response.data;
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> userData) async {
    final response = await _dio.post('/auth/register', data: userData);
    return response.data;
  }

  Future<Map<String, dynamic>> verifyOTP(String mobile, String otp) async {
    final response = await _dio.post('/auth/verify-otp', data: {
      'mobile': mobile,
      'otp': otp,
    });
    if (response.data['token'] != null) {
      await _storage.write(key: 'userToken', value: response.data['token']);
      await _storage.write(key: 'userData', value: response.data.toString());
    }
    return response.data;
  }

  Future<void> logout() async {
    await _storage.delete(key: 'userToken');
    await _storage.delete(key: 'userData');
  }

  Future<Map<String, dynamic>> firebaseAuth(Map<String, dynamic> data) async {
    final response = await _dio.post('/auth/firebase-auth', data: data);
    if (response.data['token'] != null) {
      await _storage.write(key: 'userToken', value: response.data['token']);
      await _storage.write(key: 'userData', value: response.data.toString());
    }
    return response.data;
  }

  Future<Map<String, dynamic>> getProfile() async {
    return await get('/auth/profile');
  }

  Future<void> deleteAccountOnly() async {
    // Verified from backend code: DELETE /auth/delete-account
    await _dio.delete('/auth/delete-account');
    // Note: We don't logout here to allow showing a success modal in the UI first
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    // Verified from backend code: use /auth/shop-details with PUT
    final response = await _dio.put('/auth/shop-details', data: data);
    return response.data;
  }

  Future<dynamic> get(String path) async {
    final response = await _dio.get(path);
    return response.data;
  }

  Future<dynamic> post(String endpoint, dynamic data) async {
    try {
      final response = await _dio.post(endpoint, data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> patch(String endpoint, dynamic data) async {
    try {
      final response = await _dio.patch(endpoint, data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> delete(String endpoint) async {
    try {
      final response = await _dio.delete(endpoint);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }
}
