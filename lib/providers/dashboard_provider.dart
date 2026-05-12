import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../models/invoice.dart';

class DashboardProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  
  Map<String, dynamic> _stats = {
    'todaySales': 0,
    'totalStockItems': 0,
    'outOfStock': 0,
    'lowInventory': 0,
    'allTimeSales': 0,
    'recentTransactions': []
  };
  
  bool _isLoading = false;
  
  Map<String, dynamic> get stats => _stats;
  bool get isLoading => _isLoading;
  
  DashboardProvider() {
    _loadCachedStats();
  }

  Future<void> _loadCachedStats() async {
    try {
      final cachedStatsStr = await _storage.read(key: 'cachedDashboardStats');
      if (cachedStatsStr != null) {
        _stats = json.decode(cachedStatsStr);
        notifyListeners();
      }
    } catch (e) {
      print('Error loading cached stats: $e');
    }
  }

  Future<void> fetchStats() async {
    // Show loading indicator only if we have empty cached data
    if (_stats['todaySales'] == 0 && _stats['totalStockItems'] == 0 && _stats['allTimeSales'] == 0) {
      _isLoading = true;
      notifyListeners();
    }
    
    try {
      final response = await _apiService.dio.get('/dashboard/stats');
      final data = response.data;
      if (data['stats'] != null) {
        _stats = {
          ...data['stats'],
          'recentTransactions': data['recentTransactions'] ?? [],
          'defaultersList': data['defaultersList'] ?? [],
          'shop': data['shop'],
          'success': data['success'],
        };
      } else {
        _stats = data;
      }
      // Cache the response
      await _storage.write(key: 'cachedDashboardStats', value: json.encode(_stats));
    } catch (e) {
      print('Error fetching dashboard stats: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _stats = {
      'todaySales': 0,
      'todayPending': 0,
      'totalStockItems': 0,
      'outOfStock': 0,
      'lowInventory': 0,
      'allTimeSales': 0,
      'totalPendingBalance': 0,
      'recentTransactions': [],
      'defaultersCount': 0,
      'defaultersList': []
    };
    _isLoading = false;
    _storage.delete(key: 'cachedDashboardStats');
    notifyListeners();
  }
}
