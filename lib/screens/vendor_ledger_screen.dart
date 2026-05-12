import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/business_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';
import '../models/vendor.dart';

class VendorLedgerScreen extends StatefulWidget {
  final Vendor vendor;
  const VendorLedgerScreen({super.key, required this.vendor});

  @override
  State<VendorLedgerScreen> createState() => _VendorLedgerScreenState();
}

class _VendorLedgerScreenState extends State<VendorLedgerScreen> {
  bool _isLoading = true;
  List<dynamic> _transactions = [];
  late Vendor _currentVendor;

  @override
  void initState() {
    super.initState();
    _currentVendor = widget.vendor;
    _fetchLedger();
  }

  Future<void> _fetchLedger() async {
    final data = await Provider.of<VendorProvider>(context, listen: false).fetchLedger(widget.vendor.id);
    if (mounted) {
      setState(() {
        _transactions = data is List ? data : (data['transactions'] ?? []);
        if (data is Map && data['vendor'] != null) {
          _currentVendor = Vendor.fromJson(data['vendor']);
        }
        _isLoading = false;
      });
    }
  }

  void _showPaymentModal() {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(L10n.getTranslation('vendors.recordpayment', lang), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(LucideIcons.x, size: 20)),
                ],
              ),
              const SizedBox(height: 24),
              Text(L10n.getTranslation('vendors.amountpaid', lang), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
              const SizedBox(height: 8),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: L10n.getTranslation('vendors.enteramount', lang),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              Text(L10n.getTranslation('vendors.note', lang), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: L10n.getTranslation('vendors.enternote', lang),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isSaving ? null : () async {
                    final amount = double.tryParse(amountCtrl.text) ?? 0;
                    if (amount <= 0) return;
                    
                    setModalState(() => isSaving = true);
                    final success = await Provider.of<VendorProvider>(context, listen: false).recordPayment(
                      _currentVendor.id, 
                      amount, 
                      noteCtrl.text.isEmpty ? 'Vendor Payment' : noteCtrl.text
                    );
                    
                    if (success && mounted) {
                      Navigator.pop(context);
                      _fetchLedger();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('invoicedetails.ledgerupdated', lang)), backgroundColor: const Color(0xFF1B5E20)));
                    } else {
                      setModalState(() => isSaving = false);
                    }
                  },
                  child: isSaving ? const CircularProgressIndicator(color: Colors.white) : Text(L10n.getTranslation('vendors.submitpayment', lang).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context).languageCode;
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
            Text(L10n.getTranslation('vendors.vendorledger', lang), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1.5)),
            Text(_currentVendor.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.phone, color: Color(0xFF1B5E20)),
            onPressed: () => launchUrl(Uri.parse('tel:${_currentVendor.mobile}')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Summary Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _currentVendor.pendingBalance > 0 ? const Color(0xFFB71C1C) : const Color(0xFF1B5E20),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(L10n.getTranslation('vendors.outstandingbalance', lang), style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('₹${_currentVendor.pendingBalance.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _showPaymentModal,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.plusCircle, size: 16, color: Color(0xFF1B5E20)),
                        const SizedBox(width: 8),
                        Text(L10n.getTranslation('vendors.paynow', lang), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1B5E20), fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20)))
              : RefreshIndicator(
                  onRefresh: _fetchLedger,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Text(L10n.getTranslation('vendors.transactionhistory', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      const SizedBox(height: 16),
                      if (_transactions.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              const SizedBox(height: 60),
                              Icon(LucideIcons.fileText, size: 64, color: Colors.grey[300]),
                              const SizedBox(height: 16),
                              Text(L10n.getTranslation('vendors.notransactions', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.grey)),
                            ],
                          ),
                        )
                      else
                        ..._transactions.map((t) => _buildTransactionCard(t)).toList(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> trans) {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final bool isPurchase = trans['type'] == 'Purchase';
    final statusColor = isPurchase ? Colors.green : Colors.red;
    
    String dateStr = 'N/A';
    try {
      if (trans['date'] != null && trans['date'].toString().isNotEmpty) {
        dateStr = DateFormat('dd/MM/yyyy, hh:mm a').format(DateTime.parse(trans['date'].toString()).toLocal());
      }
    } catch (e) {
      debugPrint('Error parsing date: $e');
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(isPurchase ? LucideIcons.arrowUpCircle : LucideIcons.arrowDownCircle, color: statusColor, size: 20),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isPurchase ? L10n.getTranslation('vendors.purchase', lang) : L10n.getTranslation('vendors.payment', lang), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                Text(trans['description'] ?? (isPurchase ? 'Stock Purchase' : 'Payment to Vendor'), style: TextStyle(fontSize: 12, color: Colors.grey[600], overflow: TextOverflow.ellipsis)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(LucideIcons.calendar, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${isPurchase ? '+' : '-'} ₹${(trans['amount'] ?? 0).toDouble().toStringAsFixed(0)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: statusColor)),
              Text('Bal: ₹${(trans['balanceAfter'] ?? 0).toDouble().toStringAsFixed(0)}', style: TextStyle(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
