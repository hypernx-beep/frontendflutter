import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/business_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';
import '../models/customer.dart';
import '../models/invoice.dart';

class CustomerLedgerScreen extends StatefulWidget {
  final String customerId;
  const CustomerLedgerScreen({super.key, required this.customerId});

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _ledgerData;

  @override
  void initState() {
    super.initState();
    _fetchLedger();
  }

  Future<void> _fetchLedger() async {
    final data = await Provider.of<CustomerProvider>(context, listen: false).fetchLedger(widget.customerId);
    if (mounted) {
      setState(() {
        _ledgerData = data;
        _isLoading = false;
      });
    }
  }

  void _showCollectAllConfirm(double amount, String lang) {
    if (amount <= 0) return;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(L10n.getTranslation('customers.collectconfirmtitle', lang), style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(L10n.getTranslation('customers.collectconfirmmsg', lang).replaceAll('{{amount}}', amount.toStringAsFixed(0))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.getTranslation('common.cancel', lang), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              final success = await Provider.of<CustomerProvider>(context, listen: false).collectAllPayment(widget.customerId);
              if (success && mounted) {
                _fetchLedger();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('common.success', lang)), backgroundColor: const Color(0xFF1B5E20)));
              } else if (mounted) {
                setState(() => _isLoading = false);
              }
            },
            child: Text(L10n.getTranslation('common.confirm', lang), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context).languageCode;
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20))));
    }

    final customerJson = _ledgerData?['customer'] ?? {};
    final customer = Customer.fromJson(customerJson);
    final List<dynamic> invoicesJson = _ledgerData?['invoices'] ?? _ledgerData?['transactions'] ?? [];
    final invoices = invoicesJson.map((j) => Invoice.fromJson(j)).toList();
    final double balance = (_ledgerData?['calculatedBalance'] ?? customer.pendingBalance ?? 0).toDouble();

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
            Text(L10n.getTranslation('customers.customerledger', lang).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1.5)),
            Text(customer.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.phone, color: Color(0xFF1B5E20)),
            onPressed: () => launchUrl(Uri.parse('tel:${customer.mobile}')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLedger,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Summary Banner
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [BoxShadow(color: const Color(0xFF1B5E20).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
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
                          Text('₹${balance.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 12),
                          if (balance > 0)
                            InkWell(
                              onTap: () => _showCollectAllConfirm(balance, lang),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                                    Flexible(
                                      child: Text(L10n.getTranslation('customers.collectall', lang).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1B5E20), fontSize: 12), overflow: TextOverflow.ellipsis),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                      child: const Icon(LucideIcons.creditCard, color: Colors.white, size: 32),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L10n.getTranslation('vendors.transactionhistory', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const SizedBox(height: 16),
                    if (invoices.isEmpty)
                      Container(
                        height: 300,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(LucideIcons.fileText, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(L10n.getTranslation('vendors.notransactions', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.grey)),
                          ],
                        ),
                      )
                    else
                      ...invoices.map((inv) => _buildInvoiceCard(inv, lang)).toList(),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(Invoice invoice, String lang) {
    final bool isPaid = invoice.pendingAmount <= 0;
    final bool isUnpaid = invoice.paidAmount <= 0;
    final Color statusColor = isPaid ? Colors.green : (isUnpaid ? Colors.red : Colors.orange);
    final String statusLabel = isPaid ? L10n.getTranslation('status.paid', lang).toUpperCase() : (isUnpaid ? L10n.getTranslation('status.unpaid', lang).toUpperCase() : L10n.getTranslation('status.partial', lang).toUpperCase());

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: InkWell(
        onTap: () => context.push('/invoices/details/${invoice.id}'),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                  ),
                  Text(DateFormat('dd MMM, yyyy - hh:mm a').format(invoice.createdAt), style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('#${invoice.invoiceNo}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                      Text('${invoice.items?.length ?? 0} Items', style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(L10n.getTranslation('addstock.totalpayable', lang).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                      Text('₹${invoice.grandTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text('${L10n.getTranslation('status.paid', lang)}: ₹${invoice.paidAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.green)),
                      const SizedBox(width: 15),
                      if (invoice.pendingAmount > 0)
                        Text('${L10n.getTranslation('status.unpaid', lang)}: ₹${invoice.pendingAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.red)),
                    ],
                  ),
                  const Icon(LucideIcons.chevronRight, size: 18, color: Color(0xFFE2E8F0)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
