import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'dart:math';
import '../models/product.dart';
import '../models/vendor.dart';
import '../providers/inventory_provider.dart';
import '../providers/business_provider.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;
  final String? initialSupplierName;
  const AddProductScreen({super.key, this.product, this.initialSupplierName});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _skuController;
  late TextEditingController _buyPriceController;
  late TextEditingController _sellPriceController;
  late TextEditingController _stockController;
  late TextEditingController _supplierController;
  late TextEditingController _unitValueController;

  String _selectedCategory = 'Fertilizer';
  String _selectedUnit = 'kg';
  DateTime _mfgDate = DateTime.now();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 730));
  bool _isSaving = false;

  final List<String> _categories = ['Fertilizer', 'Pesticide', 'Seeds', 'Tools'];
  final List<String> _units = ['kg', 'L', 'Bag', 'Bottle', 'Box', 'Piece', 'Gram'];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? _generateSKU());
    _buyPriceController = TextEditingController(text: p?.purchasePrice.toString() ?? '');
    _sellPriceController = TextEditingController(text: p?.sellingPrice.toString() ?? '');
    _stockController = TextEditingController(text: p?.quantity.toString() ?? '');
    _supplierController = TextEditingController(text: p?.supplierName ?? widget.initialSupplierName ?? '');
    _unitValueController = TextEditingController(text: p?.unitValue?.toString() ?? '1');

    if (p != null) {
      _selectedCategory = p.category;
      _selectedUnit = p.unit;
      if (p.manufacturingDate != null) _mfgDate = DateTime.tryParse(p.manufacturingDate!) ?? DateTime.now();
      if (p.expiryDate != null) _expiryDate = DateTime.tryParse(p.expiryDate!) ?? _expiryDate;
    }
  }

  String _generateSKU() {
    final random = Random();
    final id = random.nextInt(9000) + 1000;
    final time = DateFormat('ssmm').format(DateTime.now());
    return 'SKU-$id-$time';
  }

  void _showSelectionModal(String title, List<String> items, String currentValue, Function(String) onSelect) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isSelected = currentValue == item;
                  return ListTile(
                    title: Text(item, style: TextStyle(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF1E293B), fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    trailing: isSelected ? const Icon(LucideIcons.check, color: Color(0xFF1B5E20)) : null,
                    onTap: () {
                      onSelect(item);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    
    final Map<String, dynamic> productData = {
      'name': _nameController.text,
      'sku': _skuController.text,
      'category': _selectedCategory,
      'unit': _selectedUnit,
      'unitValue': double.tryParse(_unitValueController.text) ?? 1,
      'purchasePrice': double.tryParse(_buyPriceController.text) ?? 0,
      'sellingPrice': double.tryParse(_sellPriceController.text) ?? 0,
      'price': _sellPriceController.text,
      'quantity': double.tryParse(_stockController.text) ?? 0,
      'supplierName': _supplierController.text,
      'manufacturingDate': _mfgDate.toIso8601String(),
      'expiryDate': _expiryDate.toIso8601String(),
      'status': 'Normal',
    };

    try {
      bool success;
      if (widget.product != null) {
        success = await inventory.updateProduct(widget.product!.id, productData);
      } else {
        success = await inventory.addProduct(productData);
      }

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.product != null ? 'Product updated successfully!' : 'Product added successfully!'), backgroundColor: const Color(0xFF1B5E20)),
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

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to permanently delete this product? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL', style: TextStyle(color: Color(0xFF64748B)))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              setState(() => _isSaving = true);
              
              final inventory = Provider.of<InventoryProvider>(context, listen: false);
              final success = await inventory.deleteProduct(widget.product!.id);
              
              if (!mounted) return;
              
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product deleted successfully!'), backgroundColor: Color(0xFF1B5E20)),
                );
                context.pop(); // Go back to products list
              } else {
                setState(() => _isSaving = false);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEB5757)),
            child: const Text('DELETE NOW'),
          ),
        ],
      ),
    );
  }

  void _showVendorSelection() {
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _VendorSearchModal(
        onSelect: (vendor) {
          setState(() {
            _supplierController.text = vendor.name;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.product != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: IconButton(
            icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
            style: IconButton.styleFrom(backgroundColor: const Color(0xFFF1F3F5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => context.pop(),
          ),
        ),
        title: Text(isEdit ? 'Edit Product' : 'Add New Product', style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 20)),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(LucideIcons.trash2, color: Color(0xFFEB5757)),
              onPressed: () => _showDeleteConfirmation(),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Basic Info Section
              _buildSectionCard(
                title: 'BASIC INFORMATION',
                children: [
                  _buildLabel('Product Name *'),
                  _buildTextField(_nameController, 'e.g. DAP Fertilizer', required: true),
                  
                  _buildLabel('SKU / Batch Number *'),
                  _buildTextField(
                    _skuController, 
                    'e.g. DAP-001', 
                    required: true,
                    suffix: IconButton(
                      icon: const Icon(LucideIcons.refreshCw, size: 20, color: Color(0xFF1B5E20)),
                      onPressed: () => setState(() => _skuController.text = _generateSKU()),
                    ),
                  ),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Category'),
                            _buildSelectionTrigger(_selectedCategory, () => _showSelectionModal('Select Category', _categories, _selectedCategory, (v) => setState(() => _selectedCategory = v))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Unit'),
                            _buildSelectionTrigger(_selectedUnit, () => _showSelectionModal('Select Unit', _units, _selectedUnit, (v) => setState(() => _selectedUnit = v))),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Unit Count (e.g. 1kg, 500ml)'),
                  _buildTextField(_unitValueController, 'Enter count (1, 5, 500 etc.)', isNumeric: true),
                  
                  _buildLabel('Supplier Name'),
                  _buildSelectionTrigger(
                    _supplierController.text.isEmpty ? 'Tap to Select Supplier' : _supplierController.text, 
                    _showVendorSelection
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Pricing & Stock Section
              _buildSectionCard(
                title: 'PRICING & STOCK',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Buy Price (₹) *'),
                            _buildTextField(_buyPriceController, '0.00', isNumeric: true, required: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Sell Price (₹) *'),
                            _buildTextField(_sellPriceController, '0.00', isNumeric: true, required: true),
                          ],
                        ),
                      ),
                    ],
                  ),

                  _buildLabel('Opening Stock'),
                  _buildTextField(_stockController, '0', isNumeric: true),

                  _buildLabel('Manufacturing Date'),
                  _buildDatePickerTrigger(_mfgDate, () async {
                    final picked = await showDatePicker(context: context, initialDate: _mfgDate, firstDate: DateTime(2000), lastDate: DateTime.now());
                    if (picked != null) setState(() => _mfgDate = picked);
                  }),

                  _buildLabel('Expiry Date'),
                  _buildDatePickerTrigger(_expiryDate, () async {
                    final picked = await showDatePicker(context: context, initialDate: _expiryDate, firstDate: _mfgDate, lastDate: DateTime(2100));
                    if (picked != null) setState(() => _expiryDate = picked);
                  }),
                ],
              ),

              const SizedBox(height: 24),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                  ),
                  child: _isSaving 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(isEdit ? 'UPDATE PRODUCT' : 'SAVE PRODUCT', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1B5E20), letterSpacing: 0.5)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {bool isNumeric = false, bool required = false, Widget? suffix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF64748B)),
          filled: true,
          fillColor: Colors.white,
          suffixIcon: suffix,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE9ECEF))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE9ECEF))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1B5E20))),
        ),
        validator: (v) => (required && (v == null || v.isEmpty)) ? 'Required' : null,
      ),
    );
  }

  Widget _buildSelectionTrigger(String value, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE9ECEF)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(value, style: const TextStyle(fontSize: 16, color: Color(0xFF1E293B))),
              const Icon(LucideIcons.chevronDown, size: 20, color: Color(0xFF64748B)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePickerTrigger(DateTime date, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE9ECEF)),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.calendar, size: 20, color: Color(0xFF64748B)),
              const SizedBox(width: 12),
              Text(DateFormat('dd/MM/yyyy').format(date), style: const TextStyle(fontSize: 16, color: Color(0xFF1E293B))),
            ],
          ),
        ),
      ),
    );
  }
}

class _VendorSearchModal extends StatefulWidget {
  final Function(Vendor) onSelect;

  const _VendorSearchModal({required this.onSelect});

  @override
  State<_VendorSearchModal> createState() => _VendorSearchModalState();
}

class _VendorSearchModalState extends State<_VendorSearchModal> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final filtered = vendorProvider.vendors.where((v) => 
      v.name.toLowerCase().contains(_query.toLowerCase()) || 
      v.mobile.contains(_query)
    ).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Select Supplier', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Icon(LucideIcons.search, size: 18, color: Color(0xFF64748B)),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(hintText: 'Search vendor...', border: InputBorder.none),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: ListView(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF9B51E0).withOpacity(0.1),
                    child: const Icon(LucideIcons.userPlus, color: Color(0xFF9B51E0), size: 20),
                  ),
                  title: const Text('Add New Vendor', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF9B51E0))),
                  onTap: () async {
                    Navigator.pop(context); // Close search modal
                    // Show a quick add vendor dialog
                    _showQuickAddVendorDialog(context);
                  },
                ),
                const Divider(),
                ...filtered.map((v) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF1B5E20).withOpacity(0.1),
                    child: const Icon(LucideIcons.store, color: Color(0xFF1B5E20), size: 20),
                  ),
                  title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(v.mobile),
                  onTap: () {
                    widget.onSelect(v);
                    Navigator.pop(context);
                  },
                )).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickAddVendorDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Add New Vendor', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                  IconButton(icon: const Icon(LucideIcons.x, size: 20), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9ECEF))),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: nameController,
                  decoration: const InputDecoration(icon: Icon(LucideIcons.user, size: 18, color: Color(0xFF9B51E0)), hintText: 'Vendor Name', border: InputBorder.none, hintStyle: TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9ECEF))),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(icon: Icon(LucideIcons.phone, size: 18, color: Color(0xFF9B51E0)), hintText: 'Mobile Number', border: InputBorder.none, counterText: '', hintStyle: TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isNotEmpty && phoneController.text.length == 10) {
                      final success = await vendorProvider.addVendor({
                        'name': nameController.text,
                        'mobile': phoneController.text,
                      });
                      if (success) {
                        widget.onSelect(vendorProvider.vendors.firstWhere((v) => v.mobile == phoneController.text));
                        if (context.mounted) Navigator.pop(context);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9B51E0), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                  child: const Text('SAVE VENDOR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
