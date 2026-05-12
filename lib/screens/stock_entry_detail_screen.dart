import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';

class StockEntryDetailScreen extends StatefulWidget {
  final Map<String, dynamic> entry;
  const StockEntryDetailScreen({super.key, required this.entry});

  @override
  State<StockEntryDetailScreen> createState() => _StockEntryDetailScreenState();
}

class _StockEntryDetailScreenState extends State<StockEntryDetailScreen> {
  late Map<String, dynamic> _entry;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _entry = Map<String, dynamic>.from(widget.entry);
  }

  Map<String, dynamic> _getStatusConfig(String status) {
    switch (status) {
      case 'Delivered':
      case 'Done':
        return {'color': const Color(0xFF27AE60), 'icon': LucideIcons.checkCircle, 'bg': const Color(0xFFE9F7EF)};
      case 'Transit':
      case 'In Transit':
        return {'color': const Color(0xFF2F80ED), 'icon': LucideIcons.truck, 'bg': const Color(0xFFEBF2FC)};
      case 'Pending':
        return {'color': const Color(0xFFF2994A), 'icon': LucideIcons.clock, 'bg': const Color(0xFFFEF5ED)};
      default:
        return {'color': const Color(0xFF828282), 'icon': LucideIcons.alertCircle, 'bg': const Color(0xFFF2F2F2)};
    }
  }

  Future<void> _handleUpdateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final updated = await inventory.updateStockEntryStatus(_entry['_id'], newStatus);
    if (updated != null && mounted) {
      setState(() {
        _entry = updated;
        _isUpdating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to $newStatus'), backgroundColor: const Color(0xFF1B5E20)),
      );
    } else if (mounted) {
      setState(() => _isUpdating = false);
    }
  }

  void _showStatusModal() {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final statusOptions = ['Pending', 'In Transit', 'Delivered'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L10n.getTranslation('entrydetails.updatestatus', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
            const SizedBox(height: 20),
            ...statusOptions.map((opt) {
              final isSelected = _entry['status'] == opt || (_entry['status'] == 'Delivered' && opt == 'Delivered');
              return ListTile(
                leading: Icon(isSelected ? LucideIcons.checkCircle : LucideIcons.circle, color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF64748B)),
                title: Text(L10n.getTranslation('status.${opt.toLowerCase()}', lang), style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF1E293B))),
                onTap: () {
                  Navigator.pop(context);
                  _handleUpdateStatus(opt);
                },
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context).languageCode;
    final config = _getStatusConfig(_entry['status'] ?? 'Pending');
    final double totalAmount = double.tryParse(_entry['totalAmount'].toString()) ?? 0;
    final double paidAmount = double.tryParse(_entry['paidAmount'].toString()) ?? 0;
    final double balance = totalAmount - paidAmount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FDF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)), onPressed: () => context.pop()),
        title: Text(L10n.getTranslation('entrydetails.title', lang), style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Status Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: config['bg'], borderRadius: BorderRadius.circular(24)),
              child: Row(
                children: [
                  Icon(config['icon'], size: 32, color: config['color']),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(L10n.getTranslation('entrydetails.currentstatus', lang).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: config['color'].withOpacity(0.8), letterSpacing: 1)),
                        Text(L10n.getTranslation('status.${(_entry['status'] ?? 'pending').toString().toLowerCase()}', lang).toUpperCase(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: config['color'])),
                      ],
                    ),
                  ),
                  _isUpdating 
                    ? CircularProgressIndicator(color: config['color'], strokeWidth: 2)
                    : TextButton(
                        onPressed: _showStatusModal,
                        style: TextButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        child: Text(L10n.getTranslation('entrydetails.change', lang).toUpperCase(), style: TextStyle(color: config['color'], fontWeight: FontWeight.bold)),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Invoice Card
            _buildCard(
              icon: LucideIcons.fileText,
              iconColor: const Color(0xFF2F80ED),
              title: L10n.getTranslation('entrydetails.invoiceinfo', lang),
              child: Row(
                children: [
                  Expanded(child: _buildInfoItem(L10n.getTranslation('entrydetails.invoiceno', lang), _entry['invoiceNo'] ?? 'N/A')),
                  Expanded(child: _buildInfoItem(L10n.getTranslation('entrydetails.date', lang), DateFormat('dd/MM/yyyy').format(DateTime.parse(_entry['date'] ?? DateTime.now().toString())))),
                ],
              ),
            ),

            // Vendor Card
            _buildCard(
              icon: LucideIcons.store,
              iconColor: const Color(0xFF9B51E0),
              title: L10n.getTranslation('entrydetails.vendordetails', lang),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_entry['supplierName'] ?? 'Unknown Vendor', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                  Text(L10n.getTranslation('addproduct.supplier', lang).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                ],
              ),
            ),

            // Items Card
            _buildCard(
              icon: LucideIcons.package,
              iconColor: const Color(0xFF27AE60),
              title: L10n.getTranslation('entrydetails.itemsreceived', lang),
              child: Column(
                children: [
                  ...(_entry['items'] as List? ?? []).map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['productName'] ?? 'Unknown Product', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                              Text('${item['quantity']} ${L10n.getTranslation('entrydetails.units', lang)} × ₹${item['price']}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        Text('₹${(double.parse(item['quantity'].toString()) * double.parse(item['price'].toString())).toLocaleString()}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      ],
                    ),
                  )).toList(),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(L10n.getTranslation('entrydetails.grandtotal', lang).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      Text('₹${totalAmount.toLocaleString()}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
                    ],
                  ),
                ],
              ),
            ),

            // Payment Card
            _buildCard(
              icon: LucideIcons.indianRupee,
              iconColor: const Color(0xFFEB5757),
              title: L10n.getTranslation('entrydetails.paymentsummary', lang),
              child: Column(
                children: [
                  _buildPaymentRow(L10n.getTranslation('entrydetails.paidamount', lang), '₹${paidAmount.toLocaleString()}', const Color(0xFF27AE60)),
                  _buildPaymentRow(L10n.getTranslation('entrydetails.pendingbalance', lang), '₹${balance.toLocaleString()}', const Color(0xFFEB5757)),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _entry['paymentStatus'] == 'Paid' ? const Color(0xFFE9F7EF) : const Color(0xFFFFF0F0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        '${L10n.getTranslation('entrydetails.paymentstatus', lang).toUpperCase()}: ${L10n.getTranslation('status.${(_entry['paymentStatus'] ?? 'unpaid').toString().toLowerCase()}', lang).toUpperCase()}',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _entry['paymentStatus'] == 'Paid' ? const Color(0xFF27AE60) : const Color(0xFFEB5757)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required IconData icon, required Color iconColor, required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFFF1F5F9)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 20, color: iconColor)),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
      ],
    );
  }

  Widget _buildPaymentRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}

extension DoubleFormatting on double {
  String toLocaleString() {
    return NumberFormat('#,##,###.##').format(this);
  }
}
