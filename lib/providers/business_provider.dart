import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../models/vendor.dart';
import '../models/invoice.dart';
import '../services/api_service.dart';

class CustomerProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Customer> _customers = [];
  bool _isLoading = false;

  List<Customer> get customers => _customers;
  bool get isLoading => _isLoading;

  Future<void> fetchCustomers() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.dio.get('/customers');
      dynamic rawData = response.data;
      List<dynamic> dataList = [];
      
      if (rawData is List) {
        dataList = rawData;
      } else if (rawData is Map) {
        dataList = rawData['data'] ?? rawData['customers'] ?? [];
      }
      
      _customers = dataList.map((json) => Customer.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching customers: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addCustomer(Map<String, dynamic> customerData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.dio.post('/customers', data: customerData);
      await fetchCustomers();
      return true;
    } catch (e) {
      print('Error adding customer: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateCustomer(String customerId, Map<String, dynamic> customerData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.dio.put('/customers/$customerId', data: customerData);
      await fetchCustomers();
      return true;
    } catch (e) {
      print('Error updating customer: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> fetchLedger(String customerId) async {
    try {
        final response = await _apiService.dio.get('/customers/$customerId');
        return response.data;
    } catch (e) {
        print('Error fetching customer ledger: $e');
        return {};
    }
  }

  Future<bool> collectAllPayment(String customerId) async {
    try {
        await _apiService.dio.post('/customers/$customerId/collect-all');
        await fetchCustomers();
        return true;
    } catch (e) {
        print('Error collecting all customer payment: $e');
        return false;
    }
  }

  void clear() {
    _customers = [];
    _isLoading = false;
    notifyListeners();
  }
}

class VendorProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Vendor> _vendors = [];
  bool _isLoading = false;

  List<Vendor> get vendors => _vendors;
  bool get isLoading => _isLoading;

  Future<void> fetchVendors() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.dio.get('/vendors');
      dynamic rawData = response.data;
      List<dynamic> dataList = [];
      
      if (rawData is List) {
        dataList = rawData;
      } else if (rawData is Map) {
        dataList = rawData['data'] ?? rawData['vendors'] ?? [];
      }
      
      _vendors = dataList.map((json) => Vendor.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching vendors: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addVendor(Map<String, dynamic> vendorData) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _apiService.dio.post('/vendors', data: vendorData);
      await fetchVendors();
      return true;
    } catch (e) {
      print('Error adding vendor: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> fetchLedger(String vendorId) async {
    try {
      final response = await _apiService.dio.get('/vendors/$vendorId/ledger');
      return response.data;
    } catch (e) {
      print('Error fetching vendor ledger: $e');
      return {};
    }
  }

  Future<bool> recordPayment(String vendorId, double amount, String description) async {
    try {
      await _apiService.dio.post('/vendors/$vendorId/payment', data: {
        'amount': amount,
        'description': description,
      });
      await fetchVendors();
      return true;
    } catch (e) {
      print('Error recording vendor payment: $e');
      return false;
    }
  }

  void clear() {
    _vendors = [];
    _isLoading = false;
    notifyListeners();
  }
}

class InvoiceProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Invoice> _invoices = [];
  bool _isLoading = false;

  List<Invoice> get invoices => _invoices;
  bool get isLoading => _isLoading;

  Future<void> fetchInvoices() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.dio.get('/invoices');
      dynamic rawData = response.data;
      List<dynamic> dataList = [];
      
      if (rawData is List) {
        dataList = rawData;
      } else if (rawData is Map) {
        dataList = rawData['data'] ?? rawData['invoices'] ?? [];
      }
      
      _invoices = dataList.map((json) => Invoice.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching invoices: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> collectPayment(String invoiceId, double amount, [String? newDueDate]) async {
    try {
      final Map<String, dynamic> data = {'amountPaid': amount};
      if (newDueDate != null) {
        data['newDueDate'] = newDueDate;
      }
      await _apiService.dio.patch('/invoices/$invoiceId', data: data);
      await fetchInvoices();
      return true;
    } catch (e) {
      print('Error collecting payment: $e');
      return false;
    }
  }

  void clear() {
    _invoices = [];
    _isLoading = false;
    notifyListeners();
  }
}
