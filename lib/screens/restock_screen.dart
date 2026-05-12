import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../models/product.dart';
import '../providers/inventory_provider.dart';

class RestockScreen extends StatefulWidget {
  final Product product;
  const RestockScreen({super.key, required this.product});

  @override
  State<RestockScreen> createState() => _RestockScreenState();
}

class _RestockScreenState extends State<RestockScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _buyPriceController = TextEditingController();
  DateTime _mfgDate = DateTime.now();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 730));
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _buyPriceController.text = widget.product.purchasePrice.toString();
    if (widget.product.manufacturingDate != null) {
      _mfgDate = DateTime.tryParse(widget.product.manufacturingDate!) ?? DateTime.now();
    }
    if (widget.product.expiryDate != null) {
      _expiryDate = DateTime.tryParse(widget.product.expiryDate!) ?? _expiryDate;
    }
  }

  Future<void> _handleRestock() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);

    final double addQty = double.tryParse(_qtyController.text) ?? 0;
    final double newStock = widget.product.quantity + addQty;

    // Logic from React Native: keep earliest dates if new ones are later
    DateTime finalMfg = _mfgDate;
    DateTime finalExp = _expiryDate;
    
    if (widget.product.manufacturingDate != null) {
      final oldMfg = DateTime.tryParse(widget.product.manufacturingDate!);
      if (oldMfg != null && oldMfg.isBefore(_mfgDate)) finalMfg = oldMfg;
    }
    if (widget.product.expiryDate != null) {
      final oldExp = DateTime.tryParse(widget.product.expiryDate!);
      if (oldExp != null && oldExp.isBefore(_expiryDate)) finalExp = oldExp;
    }

    final payload = {
      'quantity': newStock,
      'purchasePrice': double.tryParse(_buyPriceController.text) ?? widget.product.purchasePrice,
      'manufacturingDate': finalMfg.toIso8601String(),
      'expiryDate': finalExp.toIso8601String(),
    };

    try {
      // We need a patchProduct method in InventoryProvider
      // For now, I'll assume addProduct handles updates if ID is provided or I'll add patchProduct
      final success = await inventory.updateProduct(widget.product.id, payload);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock updated successfully!'), backgroundColor: Color(0xFF1B5E20)),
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
    final double currentStock = widget.product.quantity;
    final double addQty = double.tryParse(_qtyController.text) ?? 0;
    final double totalStock = currentStock + addQty;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.pop(),
        ),
        title: const Text('Restock Product', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w900)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Card
              _buildProductCard(),
              const SizedBox(height: 20),
              
              // Preview Banner
              if (addQty > 0) _buildPreviewBanner(currentStock, addQty, totalStock),
              
              const SizedBox(height: 20),
              
              // Stock Details Card
              _buildCard(
                title: 'STOCK DETAILS',
                children: [
                  _buildInput(
                    label: 'Add Quantity *',
                    controller: _qtyController,
                    icon: LucideIcons.plus,
                    hint: 'e.g. 50 ${widget.product.unit}',
                    isNumeric: true,
                    suffix: widget.product.unit,
                    onChanged: (v) => setState(() {}),
                  ),
                  _buildInput(
                    label: 'Purchase Price (₹)',
                    controller: _buyPriceController,
                    icon: LucideIcons.indianRupee,
                    hint: '0.00',
                    isNumeric: true,
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Dates Card
              _buildCard(
                title: 'DATES',
                children: [
                  _buildDatePicker('Mfg Date', _mfgDate, (d) => setState(() => _mfgDate = d), LucideIcons.calendar),
                  _buildDatePicker('Expiry Date', _expiryDate, (d) => setState(() => _expiryDate = d), LucideIcons.alertCircle, isExpiry: true),
                ],
              ),
              
              const SizedBox(height: 32),
              
              // Save Button
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleRestock,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                  ),
                  child: _isSaving 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.checkCircle, color: Colors.white),
                          SizedBox(width: 12),
                          Text('SAVE RESTOCK', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        ],
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFF1B5E20).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(LucideIcons.package, color: Color(0xFF1B5E20), size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.product.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                Text('${widget.product.category} • ${widget.product.unit}', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B5E20).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Current Stock: ${widget.product.quantity} ${widget.product.unit}',
                    style: const TextStyle(color: Color(0xFF1B5E20), fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewBanner(double current, double add, double total) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.trendingUp, color: Color(0xFF10B981), size: 20),
          const SizedBox(width: 12),
          Text(
            '$current + $add = ',
            style: const TextStyle(color: Color(0xFF10B981), fontSize: 15, fontWeight: FontWeight.w600),
          ),
          Text(
            '$total ${widget.product.unit}',
            style: const TextStyle(color: Color(0xFF10B981), fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20), letterSpacing: 1)),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    bool isNumeric = false,
    String? suffix,
    Function(String)? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
            onChanged: onChanged,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 20, color: const Color(0xFF64748B)),
              hintText: hint,
              suffixText: suffix,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime date, Function(DateTime) onSelect, IconData icon, {bool isExpiry = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(primary: Color(0xFF1B5E20)),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) onSelect(picked);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: isExpiry ? const Color(0xFFEF4444) : const Color(0xFF1B5E20)),
                  const SizedBox(width: 12),
                  Text(DateFormat('dd/MM/yyyy').format(date), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
