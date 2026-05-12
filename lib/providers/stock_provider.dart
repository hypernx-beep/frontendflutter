import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/stock_entry.dart';

class StockProvider with ChangeNotifier {
  List<StockEntry> _entries = [];
  bool _isLoading = false;
  Map<String, double> _totals = {
    'totalPurchase': 0.0,
    'totalPaid': 0.0,
    'totalUnpaid': 0.0,
  };

  List<StockEntry> get entries => _entries;
  bool get isLoading => _isLoading;
  Map<String, double> get totals => _totals;

  final ApiService _apiService = ApiService();

  Future<void> fetchStockEntries() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/inventory/stock-entries');
      if (response != null) {
        final List<dynamic> entriesData = response is List ? response : (response['entries'] ?? []);
        _entries = entriesData.map((e) => StockEntry.fromJson(e)).toList();
        
        if (response is Map && response.containsKey('totals')) {
          _totals['totalPurchase'] = (response['totals']['totalPurchase'] ?? 0).toDouble();
          _totals['totalPaid'] = (response['totals']['totalPaid'] ?? 0).toDouble();
          _totals['totalUnpaid'] = (response['totals']['totalUnpaid'] ?? 0).toDouble();
        }
      }
    } catch (e) {
      print('Error fetching stock entries: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _entries = [];
    _isLoading = false;
    _totals = {
      'totalPurchase': 0.0,
      'totalPaid': 0.0,
      'totalUnpaid': 0.0,
    };
    notifyListeners();
  }
}
