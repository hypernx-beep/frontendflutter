import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class InventoryProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Product> _products = [];
  List<dynamic> _stockEntries = [];
  Map<String, dynamic> _stockTotals = {'totalPurchase': 0, 'totalPaid': 0, 'totalUnpaid': 0};
  bool _isLoading = false;

  List<Product> get products => _products;
  List<dynamic> get stockEntries => _stockEntries;
  Map<String, dynamic> get stockTotals => _stockTotals;
  bool get isLoading => _isLoading;

  Future<void> fetchProducts() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.get('/inventory');
      final List<dynamic> data = response is List ? response : (response['data'] ?? []);
      _products = data.map((item) => Product.fromJson(item)).toList();
    } catch (e) {
      print('Error fetching products: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchStockEntries() async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _apiService.get('/inventory/stock-entries');
      if (data is Map) {
        _stockEntries = data['entries'] ?? [];
        _stockTotals = data['totals'] ?? _stockTotals;
      } else {
        _stockEntries = data as List;
      }
    } catch (e) {
      print('Error fetching stock entries: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addProduct(Map<String, dynamic> productData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.post('/inventory', productData);
      await fetchProducts();
      return true;
    } on DioException catch (e) {
      print('Error adding product: ${e.response?.data ?? e.message}');
      return false;
    } catch (e) {
      print('Unexpected error adding product: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addStockEntry(Map<String, dynamic> entryData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.post('/inventory/stock-entries', entryData);
      await fetchStockEntries();
      return true;
    } on DioException catch (e) {
      print('Error adding stock entry: ${e.response?.data ?? e.message}');
      rethrow;
    } catch (e) {
      print('Unexpected error adding stock entry: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProduct(String id, Map<String, dynamic> productData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.patch('/inventory/$id', productData);
      await fetchProducts();
      return true;
    } on DioException catch (e) {
      print('Error updating product: ${e.response?.data ?? e.message}');
      return false;
    } catch (e) {
      print('Unexpected error updating product: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> updateStockEntryStatus(String id, String status) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.patch('/inventory/stock-entries/$id', {'status': status});
      await fetchStockEntries();
      return response;
    } on DioException catch (e) {
      print('Error updating stock status: ${e.response?.data ?? e.message}');
      return null;
    } catch (e) {
      print('Unexpected error updating stock status: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteProduct(String id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.delete('/inventory/$id');
      await fetchProducts();
      return true;
    } on DioException catch (e) {
      print('Error deleting product: ${e.response?.data ?? e.message}');
      return false;
    } catch (e) {
      print('Unexpected error deleting product: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _products = [];
    _stockEntries = [];
    _stockTotals = {'totalPurchase': 0, 'totalPaid': 0, 'totalUnpaid': 0};
    _isLoading = false;
    notifyListeners();
  }
}
