import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../providers/inventory_provider.dart';
import '../providers/business_provider.dart';
import '../models/product.dart';
import '../models/vendor.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';
import 'add_product_screen.dart';

class AddStockScreen extends StatefulWidget {
  const AddStockScreen({super.key});

  @override
  State<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends State<AddStockScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _invoiceController = TextEditingController(text: 'INV-${1000 + (DateTime.now().millisecond % 9000)}');
  final TextEditingController _paidAmountController = TextEditingController(text: '0');
  DateTime _invoiceDate = DateTime.now();
  
  String _vendorType = 'select'; // 'select' or 'add'
  Vendor? _selectedVendor; 
  final TextEditingController _newVendorName = TextEditingController();
  final TextEditingController _newVendorPhone = TextEditingController();

  List<Map<String, dynamic>> _items = [
    {'id': DateTime.now().millisecondsSinceEpoch, 'name': '', 'productId': '', 'quantity': '', 'price': ''}
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<InventoryProvider>(context, listen: false).fetchProducts();
      Provider.of<VendorProvider>(context, listen: false).fetchVendors();
    });
  }

  double _calculateTotal() {
    double total = 0;
    for (var item in _items) {
      final qty = double.tryParse(item['quantity'].toString()) ?? 0;
      final price = double.tryParse(item['price'].toString()) ?? 0;
      total += qty * price;
    }
    return total;
  }

  void _showProductSearch(int index) {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    
    // Determine the current vendor name to filter products
    String? currentVendorName;
    if (_vendorType == 'select' && _selectedVendor != null) {
      currentVendorName = _selectedVendor!.name;
    } else if (_vendorType == 'add' && _newVendorName.text.isNotEmpty) {
      currentVendorName = _newVendorName.text;
    }

    // Filter products based on vendor name if available
    final filteredProducts = currentVendorName != null
        ? inventory.products.where((p) => 
            (p.supplierName ?? '').toLowerCase() == currentVendorName!.toLowerCase()).toList()
        : inventory.products;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SearchModal(
        title: '${L10n.getTranslation('common.select', lang)} ${L10n.getTranslation('addstock.product', lang)}',
        items: filteredProducts,
        itemBuilder: (p) => ListTile(
          leading: const CircleAvatar(backgroundColor: Color(0xFFE9F7EF), child: Icon(LucideIcons.package, color: Color(0xFF27AE60))),
          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('SKU: ${p.sku} • Stock: ${p.quantity} ${p.unit}'),
          onTap: () {
            setState(() {
              _items[index]['name'] = p.name;
              _items[index]['productId'] = p.id;
              _items[index]['price'] = p.purchasePrice.toString();
            });
            Navigator.pop(context);
          },
        ),
        extraActions: [
          ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFFEF5ED), child: Icon(LucideIcons.plus, color: Color(0xFFF2994A))),
            title: Text(L10n.getTranslation('addstock.addnew', lang), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF2994A))),
            subtitle: Text(currentVendorName != null ? 'Add for $currentVendorName' : 'Register a new product'),
            onTap: () async {
              Navigator.pop(context); // Close search modal
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddProductScreen(initialSupplierName: currentVendorName),
                ),
              );
              // After returning, the products list in provider should be updated
              _showProductSearch(index); // Re-open the search modal
            },
          ),
          const Divider(),
        ],
      ),
    );
  }

  void _showVendorSearch() {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SearchModal(
        title: L10n.getTranslation('addstock.selectvendor', lang),
        items: vendorProvider.vendors,
        itemBuilder: (v) => ListTile(
          leading: const CircleAvatar(backgroundColor: Color(0xFFEBF2FC), child: Icon(LucideIcons.store, color: Color(0xFF2F80ED))),
          title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(v.mobile),
          onTap: () {
            setState(() {
              _selectedVendor = v;
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (_vendorType == 'select' && _selectedVendor == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a vendor')));
      return;
    }
    if (_vendorType == 'add' && (_newVendorName.text.isEmpty || _newVendorPhone.text.length != 10)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter valid vendor name and 10-digit mobile number')));
      return;
    }
    if (_items.any((i) => i['productId'] == '' || i['quantity'] == '' || i['price'] == '')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all item details')));
      return;
    }

    setState(() => _isSaving = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);

    try {
      String finalVendorName = '';
      String? finalVendorId;

      if (_vendorType == 'add') {
        final success = await vendorProvider.addVendor({
          'name': _newVendorName.text,
          'mobile': _newVendorPhone.text,
        });
        if (!success) throw Exception('Failed to create new vendor');
        
        // Find the newly created vendor
        final newVendor = vendorProvider.vendors.firstWhere((v) => v.mobile == _newVendorPhone.text);
        finalVendorName = newVendor.name;
        finalVendorId = newVendor.id;
      } else {
        finalVendorName = _selectedVendor!.name;
        finalVendorId = _selectedVendor!.id;
      }
      
      print('DEBUG: VERSION 4 - WITH TYPE: Purchase');
      final total = _calculateTotal();
      final paid = double.tryParse(_paidAmountController.text) ?? 0;

      final payload = {
        'invoiceNo': _invoiceController.text,
        'date': _invoiceDate.toUtc().toIso8601String(),
        'supplierName': finalVendorName,
        'vendorId': finalVendorId,
        'totalAmount': total,
        'paidAmount': paid,
        'type': 'Purchase',
        'items': _items.map((i) {
          final qty = double.tryParse(i['quantity'].toString()) ?? 0.0;
          final price = double.tryParse(i['price'].toString()) ?? 0.0;
          return {
            'productId': i['productId'].toString(),
            'productName': i['name'].toString(),
            'quantity': qty == qty.toInt() ? qty.toInt() : qty,
            'price': price == price.toInt() ? price.toInt() : price,
          };
        }).toList(),
        'status': 'Delivered',
        'paymentStatus': paid >= total ? 'Paid' : (paid > 0 ? 'Partial' : 'Unpaid'),
      };

      print('DEBUG: Sending Payload: $payload');
      final response = await inventory.addStockEntry(payload);
      if (response && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock added successfully!'), backgroundColor: Color(0xFF1B5E20)));
        context.pop();
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save stock entry. Please check console for details.'), backgroundColor: Colors.red));
      }
    } catch (e) {
      print('DEBUG: Save Catch Error: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context).languageCode;
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 4,
        leading: IconButton(icon: const Icon(LucideIcons.chevronLeft), onPressed: () => context.pop()),
        title: Text(L10n.getTranslation('addstock.title', lang), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildCard(
                    title: L10n.getTranslation('addstock.invoicedetails', lang).toUpperCase(),
                    icon: LucideIcons.hash,
                    color: const Color(0xFF2F80ED),
                    children: [
                      _buildInput(_invoiceController, L10n.getTranslation('addstock.invoicenumber', lang), LucideIcons.hash, color: const Color(0xFF2F80ED)),
                      _buildSelector(L10n.getTranslation('addstock.invoicedate', lang), DateFormat('dd/MM/yyyy').format(_invoiceDate), LucideIcons.calendar, color: const Color(0xFF2F80ED), onTap: () async {
                        final picked = await showDatePicker(context: context, initialDate: _invoiceDate, firstDate: DateTime(2000), lastDate: DateTime.now());
                        if (picked != null) setState(() => _invoiceDate = picked);
                      }),
                    ],
                  ),

                  _buildCard(
                    title: L10n.getTranslation('addstock.vendorinfo', lang).toUpperCase(),
                    icon: LucideIcons.store,
                    color: const Color(0xFF9B51E0),
                    children: [
                      _buildToggle(),
                      const SizedBox(height: 16),
                      _vendorType == 'select' 
                        ? _buildSelector(L10n.getTranslation('addproduct.supplier', lang), _selectedVendor?.name ?? L10n.getTranslation('addstock.taptoselectvendor', lang), LucideIcons.store, color: const Color(0xFF9B51E0), onTap: _showVendorSearch)
                        : Column(
                            children: [
                              _buildInput(_newVendorName, L10n.getTranslation('addproduct.supplier', lang), LucideIcons.user, color: const Color(0xFF9B51E0)),
                              _buildInput(_newVendorPhone, L10n.getTranslation('auth.mobilelabel', lang), LucideIcons.phone, color: const Color(0xFF9B51E0), isNumeric: true, maxLength: 10),
                            ],
                          ),
                    ],
                  ),

                  _buildCard(
                    title: L10n.getTranslation('addstock.itemslist', lang).toUpperCase(),
                    icon: LucideIcons.package,
                    color: const Color(0xFF27AE60),
                    children: [
                      ..._items.asMap().entries.map((entry) => _buildItemBlock(entry.value, entry.key)),
                      const SizedBox(height: 12),
                      _buildAddMoreBtn(),
                    ],
                  ),

                  _buildCard(
                    title: L10n.getTranslation('addstock.billing', lang).toUpperCase(),
                    icon: LucideIcons.indianRupee,
                    color: const Color(0xFFEB5757),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(L10n.getTranslation('addstock.totalpayable', lang), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                          Text('₹${NumberFormat('#,##,###').format(_calculateTotal())}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildInput(_paidAmountController, L10n.getTranslation('addstock.paidamount', lang), LucideIcons.indianRupee, color: const Color(0xFF27AE60), isNumeric: true, onChanged: (v) => setState((){})),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 4),
                child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : Text(L10n.getTranslation('addstock.savetodatabase', lang).toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 20, color: color)),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInput(TextEditingController controller, String hint, IconData icon, {Color color = const Color(0xFF94A3B8), bool isNumeric = false, int? maxLength, Function(String)? onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: const Color(0xFFF9FBFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5)),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller, 
              onChanged: (v) { if (onChanged != null) onChanged(v); }, 
              keyboardType: isNumeric ? TextInputType.number : TextInputType.text, 
              inputFormatters: [
                if (isNumeric) FilteringTextInputFormatter.digitsOnly,
                if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
              ],
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), 
              decoration: InputDecoration(
                hintText: hint, 
                border: InputBorder.none, 
                hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                counterText: '',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelector(String label, String value, IconData icon, {required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: const Color(0xFFF9FBFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5)),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
                  Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                ],
              ),
            ),
            Icon(LucideIcons.chevronDown, size: 18, color: color),
          ],
        ),
      ),
    );
  }

  Widget _buildToggle() {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          _buildToggleButton(L10n.getTranslation('addstock.fromlist', lang), _vendorType == 'select', () => setState(() => _vendorType = 'select')),
          _buildToggleButton(L10n.getTranslation('addstock.addnew', lang), _vendorType == 'add', () => setState(() => _vendorType = 'add')),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String text, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          decoration: BoxDecoration(color: active ? const Color(0xFF9B51E0) : Colors.transparent, borderRadius: BorderRadius.circular(10), boxShadow: active ? [BoxShadow(color: const Color(0xFF9B51E0).withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))] : null),
          alignment: Alignment.center,
          child: Text(text, style: TextStyle(color: active ? Colors.white : const Color(0xFF64748B), fontWeight: FontWeight.w800, fontSize: 13)),
        ),
      ),
    );
  }

  Widget _buildItemBlock(Map<String, dynamic> item, int index) {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final colors = [const Color(0xFFE9F7EF), const Color(0xFFEBF2FC), const Color(0xFFFEF5ED)];
    final color = colors[index % colors.length];
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.5))),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${L10n.getTranslation('addstock.product', lang)} #${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF1E293B))),
              if (_items.length > 1) IconButton(icon: const Icon(LucideIcons.trash2, size: 16, color: Color(0xFFEB5757)), onPressed: () => setState(() => _items.removeAt(index))),
            ],
          ),
          const SizedBox(height: 10),
          _buildSelector(L10n.getTranslation('addstock.product', lang), item['name'] == '' ? L10n.getTranslation('addstock.taptoselectproduct', lang) : item['name'], LucideIcons.package, color: const Color(0xFF27AE60), onTap: () => _showProductSearch(index)),
          Row(
            children: [
              Expanded(child: _buildItemInput(item, 'quantity', L10n.getTranslation('addstock.qty', lang), LucideIcons.scale)),
              const SizedBox(width: 10),
              Expanded(child: _buildItemInput(item, 'price', L10n.getTranslation('addstock.price', lang), LucideIcons.indianRupee)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemInput(Map<String, dynamic> item, String key, String hint, IconData icon) {
    return Container(
      height: 48,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF27AE60).withOpacity(0.2))),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF27AE60)),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => item[key] = v),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              controller: TextEditingController(text: item[key].toString())..selection = TextSelection.fromPosition(TextPosition(offset: item[key].toString().length)),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              decoration: InputDecoration(hintText: hint, border: InputBorder.none, hintStyle: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddMoreBtn() {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    return InkWell(
      onTap: () => setState(() => _items.add({'id': DateTime.now().millisecondsSinceEpoch, 'name': '', 'productId': '', 'quantity': '', 'price': ''})),
      child: Container(
        height: 52,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1B5E20), style: BorderStyle.solid, width: 2)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(LucideIcons.plus, size: 20, color: Color(0xFF1B5E20)), const SizedBox(width: 8), Text(L10n.getTranslation('addstock.addmoreitems', lang).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1B5E20)))]),
      ),
    );
  }
}

class _SearchModal extends StatefulWidget {
  final String title;
  final List<dynamic> items;
  final Widget Function(dynamic) itemBuilder;
  final List<Widget>? extraActions;

  const _SearchModal({required this.title, required this.items, required this.itemBuilder, this.extraActions});

  @override
  State<_SearchModal> createState() => _SearchModalState();
}

class _SearchModalState extends State<_SearchModal> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.where((i) {
      if (i is Product) return i.name.toLowerCase().contains(_query.toLowerCase()) || i.sku.toLowerCase().contains(_query.toLowerCase());
      if (i is Vendor) return i.name.toLowerCase().contains(_query.toLowerCase()) || i.mobile.contains(_query);
      return false;
    }).toList();
    
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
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
                Expanded(child: TextField(onChanged: (v) => setState(() => _query = v), decoration: const InputDecoration(hintText: 'Search...', border: InputBorder.none))),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: ListView(
              children: [
                if (widget.extraActions != null) ...widget.extraActions!,
                ...filtered.map((item) => widget.itemBuilder(item)).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
