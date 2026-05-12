import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/inventory_provider.dart';
import '../providers/business_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/auth_provider.dart';
import '../models/product.dart';
import 'package:krishi_seva/models/customer.dart';
import '../services/api_service.dart';
import '../utils/l10n.dart';

class CreateInvoiceScreen extends StatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  final ApiService _apiService = ApiService();

  // Customer
  Customer? _selectedCustomer;
  final TextEditingController _customerNameCtrl = TextEditingController();
  final TextEditingController _customerMobileCtrl = TextEditingController();
  final TextEditingController _customerAddressCtrl = TextEditingController();
  bool _isWalkIn = true;

  // Invoice Items
  final List<Map<String, dynamic>> _items = [];

  // Payment
  final TextEditingController _paidAmountCtrl = TextEditingController(text: '0');
  final TextEditingController _taxCtrl = TextEditingController(text: '0');
  String _paymentMode = 'Cash';
  final List<String> _paymentModes = ['Cash', 'UPI'];
  DateTime? _dueDate;

  // Notes
  final TextEditingController _notesCtrl = TextEditingController();

  bool _isSaving = false;

  double get _subtotal => _items.fold(0, (sum, item) => sum + (item['price'] as double) * (item['qty'] as int));
  double get _taxAmount => _subtotal * ((double.tryParse(_taxCtrl.text) ?? 0) / 100);
  double get _grandTotal => _subtotal + _taxAmount;
  double get _paidAmount => double.tryParse(_paidAmountCtrl.text) ?? 0;
  double get _pendingAmount => _grandTotal - _paidAmount;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<InventoryProvider>(context, listen: false).fetchProducts();
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
      
      // Check for extra data (from Home Screen search)
      final state = GoRouter.of(context).routeInformationProvider.value.uri.toString();
      // Since GoRouter doesn't easily expose 'extra' in initState of a stateful widget via GoRouter.of(context)
      // We'll rely on the fact that this screen is pushed with extra.
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
    if (extra != null) {
      if (extra.containsKey('customer')) {
        _selectedCustomer = extra['customer'] as Customer;
        _isWalkIn = false;
      } else if (extra.containsKey('name')) {
        _customerNameCtrl.text = extra['name'];
        _isWalkIn = true;
      }
    }
  }

  void _addItem(Product product) {
    final existing = _items.indexWhere((i) => i['id'] == product.id);
    setState(() {
      if (existing != -1) {
        _items[existing]['qty'] = (_items[existing]['qty'] as int) + 1;
        _items[existing]['qtyCtrl'].text = _items[existing]['qty'].toString();
      } else {
        _items.add({
          'id': product.id,
          'name': product.name,
          'price': product.sellingPrice,
          'qty': 1,
          'qtyCtrl': TextEditingController(text: '1'),
          'unit': product.unit,
          'maxQty': product.quantity,
        });
      }
    });
  }

  void _removeItem(int index) {
    _items[index]['qtyCtrl'].dispose();
    setState(() => _items.removeAt(index));
  }

  Future<void> _saveInvoice() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one item'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final data = {
        'customerName': _isWalkIn
            ? (_customerNameCtrl.text.isEmpty ? 'Walk-in Customer' : _customerNameCtrl.text)
            : _selectedCustomer?.name ?? 'Walk-in Customer',
        'customerMobile': _isWalkIn ? _customerMobileCtrl.text : _selectedCustomer?.mobile,
        'customerAddress': _isWalkIn ? _customerAddressCtrl.text : _selectedCustomer?.billingAddress,
        'customerId': _isWalkIn ? null : _selectedCustomer?.id,
        'invoiceNo': 'INV-${DateTime.now().millisecondsSinceEpoch}',
        'dueDate': _dueDate?.toIso8601String(),
        'items': _items.map((i) => {
          'productId': i['id'],
          'productName': i['name'],
          'quantity': i['qty'],
          'price': i['price'],
          'discount': 0,
          'total': (i['price'] as double) * (i['qty'] as int),
        }).toList(),
        'subtotal': _subtotal,
        'taxPercent': double.tryParse(_taxCtrl.text) ?? 0,
        'taxAmount': _taxAmount,
        'grandTotal': _grandTotal,
        'paidAmount': _paidAmount,
        'pendingAmount': _pendingAmount,
        'paymentMode': _paymentMode,
        'notes': _notesCtrl.text,
        'termsAndConditions': 'Standard terms apply.',
      };

      await _apiService.post('/invoices', data);
      
      if (mounted) {
        Provider.of<InvoiceProvider>(context, listen: false).fetchInvoices();
        Provider.of<InventoryProvider>(context, listen: false).fetchProducts();
        Provider.of<DashboardProvider>(context, listen: false).fetchStats();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Invoice created successfully!'), backgroundColor: Color(0xFF1B5E20)),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final customerProvider = Provider.of<CustomerProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L10n.getTranslation('common.app_name', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1.5)),
            Text(L10n.getTranslation('createinvoice.title', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- CUSTOMER SECTION ---
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.user, color: Color(0xFF1B5E20), size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              L10n.getTranslation('createinvoice.selectcustomer', Provider.of<AuthProvider>(context, listen: false).languageCode),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildToggle(L10n.getTranslation('createinvoice.walkin', Provider.of<AuthProvider>(context, listen: false).languageCode), _isWalkIn, () => setState(() { _isWalkIn = true; _selectedCustomer = null; })),
                            const SizedBox(width: 8),
                            _buildToggle(L10n.getTranslation('createinvoice.savedcustomer', Provider.of<AuthProvider>(context, listen: false).languageCode), !_isWalkIn, () => setState(() => _isWalkIn = false)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isWalkIn) ...[
                    TextField(
                      controller: _customerNameCtrl,
                      decoration: InputDecoration(
                        hintText: L10n.getTranslation('createinvoice.fullname', Provider.of<AuthProvider>(context, listen: false).languageCode),
                        prefixIcon: const Icon(LucideIcons.user, size: 18, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _customerMobileCtrl,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: InputDecoration(
                        hintText: L10n.getTranslation('createinvoice.mobilenumber', Provider.of<AuthProvider>(context, listen: false).languageCode),
                        prefixIcon: const Icon(LucideIcons.phone, size: 18, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _customerAddressCtrl,
                      decoration: InputDecoration(
                        hintText: L10n.getTranslation('createinvoice.billingaddress', Provider.of<AuthProvider>(context, listen: false).languageCode),
                        prefixIcon: const Icon(LucideIcons.mapPin, size: 18, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ] else
                    DropdownButtonFormField<Customer>(
                      value: _selectedCustomer != null && customerProvider.customers.contains(_selectedCustomer) 
                             ? customerProvider.customers.firstWhere((c) => c.id == _selectedCustomer!.id)
                             : null,
                      hint: Text(L10n.getTranslation('createinvoice.selectcustomer', Provider.of<AuthProvider>(context, listen: false).languageCode)),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                      items: customerProvider.customers.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
                      onChanged: (c) => setState(() => _selectedCustomer = c),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // --- ITEMS SECTION ---
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        const Icon(LucideIcons.package, color: Color(0xFF1B5E20), size: 20),
                        const SizedBox(width: 8),
                        Text(L10n.getTranslation('createinvoice.billitems', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      ]),
                      GestureDetector(
                        onTap: () => _showProductPicker(inventory.products),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(12)),
                          child: Row(children: [
                            const Icon(LucideIcons.plus, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text(L10n.getTranslation('common.add', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                          ]),
                        ),
                      ),
                    ],
                  ),
                  if (_items.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ..._items.asMap().entries.map((e) => _buildItemRow(e.key, e.value)),
                  ] else ...[
                    const SizedBox(height: 20),
                    Center(
                      child: Column(children: [
                        const Icon(LucideIcons.shoppingCart, size: 40, color: Color(0xFFE2E8F0)),
                        const SizedBox(height: 8),
                        Text(L10n.getTranslation('createinvoice.noitems', Provider.of<AuthProvider>(context, listen: false).languageCode), style: TextStyle(color: Colors.grey[500])),
                      ]),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // --- TOTAL SUMMARY ---
            if (_items.isNotEmpty)
              _buildCard(
                child: Column(
                  children: [
                    _buildSummaryRow(L10n.getTranslation('invoicedetails.subtotal', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${_subtotal.toStringAsFixed(2)}', bold: false),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(L10n.getTranslation('invoicedetails.tax', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Color(0xFF64748B), fontSize: 14)),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 60,
                              height: 32,
                              child: TextField(
                                controller: _taxCtrl,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  contentPadding: EdgeInsets.zero,
                                  suffixText: '%',
                                  filled: true,
                                  fillColor: const Color(0xFFF1F5F9),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text('₹${_taxAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _buildSummaryRow(L10n.getTranslation('invoicedetails.grandtotal', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${_grandTotal.toStringAsFixed(2)}', bold: true, color: const Color(0xFF1B5E20)),
                  ],
                ),
              ),

            if (_items.isNotEmpty) ...[
              const SizedBox(height: 16),

              // --- PAYMENT SECTION ---
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(LucideIcons.wallet, color: Color(0xFF1B5E20), size: 20),
                      const SizedBox(width: 8),
                      Text(L10n.getTranslation('createinvoice.payment', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    ]),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _paidAmountCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: '${L10n.getTranslation('invoicedetails.paid', Provider.of<AuthProvider>(context, listen: false).languageCode)} (₹)',
                        prefixIcon: const Icon(LucideIcons.indianRupee, size: 18, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Payment mode chips
                    Wrap(
                      spacing: 8,
                      children: _paymentModes.map((mode) {
                        final isSelected = _paymentMode == mode;
                        return GestureDetector(
                          onTap: () => setState(() => _paymentMode = mode),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFE2E8F0)),
                            ),
                            child: Text(mode, style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_paymentMode == 'Credit' || _pendingAmount > 0) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().add(const Duration(days: 7)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) setState(() => _dueDate = date);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.calendar, size: 18, color: Color(0xFF64748B)),
                              const SizedBox(width: 12),
                              Text(
                                _dueDate == null 
                                  ? L10n.getTranslation('createinvoice.selectduedate', Provider.of<AuthProvider>(context, listen: false).languageCode)
                                  : '${L10n.getTranslation('invoicedetails.duedate', Provider.of<AuthProvider>(context, listen: false).languageCode)}: ${DateFormat('dd/MM/yyyy').format(_dueDate!)}',
                                style: TextStyle(
                                  color: _dueDate == null ? const Color(0xFF64748B) : const Color(0xFF1E293B),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              const Icon(LucideIcons.chevronDown, size: 16, color: Color(0xFF64748B)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFF5F5), borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(L10n.getTranslation('invoicedetails.balance', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
                            Text('₹${_pendingAmount.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w900, fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // --- NOTES ---
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(LucideIcons.fileText, color: Color(0xFF1B5E20), size: 20),
                      SizedBox(width: 8),
                      Text(L10n.getTranslation('common.notes', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: L10n.getTranslation('createinvoice.notesplaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // --- SAVE BUTTON ---
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveInvoice,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    elevation: 4,
                    shadowColor: const Color(0xFF1B5E20).withOpacity(0.3),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(L10n.getTranslation('createinvoice.savebill', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: child,
    );
  }

  Widget _buildToggle(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(color: active ? Colors.white : const Color(0xFF64748B), fontWeight: FontWeight.w700, fontSize: 12)),
      ),
    );
  }

  Widget _buildItemRow(int index, Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text('₹${(item['price'] as double).toStringAsFixed(2)} / ${item['unit']}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
          ),
          // Qty controls
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    if ((item['qty'] as int) > 1) {
                      item['qty'] = (item['qty'] as int) - 1;
                      item['qtyCtrl'].text = item['qty'].toString();
                    } else {
                      _removeItem(index);
                    }
                  });
                },
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(LucideIcons.minus, size: 14, color: Color(0xFFEF4444)),
                ),
              ),
              Container(
                width: 45, 
                alignment: Alignment.center,
                child: TextField(
                  controller: item['qtyCtrl'],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                  ),
                  onChanged: (val) {
                    final int? newQty = int.tryParse(val);
                    if (newQty != null && newQty >= 0) {
                      setState(() {
                        item['qty'] = newQty;
                      });
                    }
                  },
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    item['qty'] = (item['qty'] as int) + 1;
                    item['qtyCtrl'].text = item['qty'].toString();
                  });
                },
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: const Color(0xFF1B5E20).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(LucideIcons.plus, size: 14, color: Color(0xFF1B5E20)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Text('₹${((item['price'] as double) * (item['qty'] as int)).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1B5E20))),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool bold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: TextStyle(color: const Color(0xFF64748B), fontWeight: bold ? FontWeight.w700 : FontWeight.w500, fontSize: bold ? 16 : 14))),
        Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: bold ? 18 : 15, color: color ?? const Color(0xFF1E293B))),
      ],
    );
  }

  void _showProductPicker(List<Product> products) {
    final searchCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Container(width: 40, height: 4, margin: const EdgeInsets.only(top: 12), decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: searchCtrl,
                  onChanged: (v) => setSheet(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(LucideIcons.search, size: 18),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: products.where((p) => p.name.toLowerCase().contains(searchCtrl.text.toLowerCase()) && p.quantity > 0).map((product) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: const Color(0xFF1B5E20).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(LucideIcons.package, color: Color(0xFF1B5E20), size: 20),
                      ),
                      title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('₹${product.sellingPrice} / ${product.unit} • Stock: ${product.quantity}', style: const TextStyle(fontSize: 12)),
                      trailing: GestureDetector(
                        onTap: () {
                          _addItem(product);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(LucideIcons.plus, color: Colors.white, size: 18),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
