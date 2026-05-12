import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/business_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';
import '../models/invoice.dart';

class TodayDueScreen extends StatefulWidget {
  const TodayDueScreen({super.key});

  @override
  State<TodayDueScreen> createState() => _TodayDueScreenState();
}

class _TodayDueScreenState extends State<TodayDueScreen> {
  bool _isLoading = true;
  List<Invoice> _dueInvoices = [];

  @override
  void initState() {
    super.initState();
    _fetchTodayDue();
  }

  Future<void> _fetchTodayDue() async {
    setState(() => _isLoading = true);
    final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
    // We'll use a filtered fetch or local filter if we have all.
    // But since we added backend support for ?dueDate=today, let's use it if available.
    // For now, let's filter from existing invoices to be fast, or re-fetch.
    await invoiceProvider.fetchInvoices(); 
    
    if (mounted) {
      final now = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      
      setState(() {
        _dueInvoices = invoiceProvider.invoices.where((inv) {
          if (inv.dueDate == null || inv.pendingAmount <= 0) return false;
          return DateFormat('yyyy-MM-dd').format(inv.dueDate!) == todayStr;
        }).toList();
        _isLoading = false;
      });
    }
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
        title: Text(
          L10n.getTranslation('home.todayduetitle', lang),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20)))
          : _dueInvoices.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.calendarCheck, size: 64, color: Color(0xFFE2E8F0)),
                      const SizedBox(height: 16),
                      Text(
                        L10n.getTranslation('home.notodaydue', lang),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchTodayDue,
                  color: const Color(0xFF1B5E20),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _dueInvoices.length,
                    itemBuilder: (context, index) {
                      final inv = _dueInvoices[index];
                      return _buildInvoiceCard(inv, lang);
                    },
                  ),
                ),
    );
  }

  Widget _buildInvoiceCard(Invoice inv, String lang) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ListTile(
        onTap: () => context.push('/invoices/details/${inv.id}'),
        contentPadding: const EdgeInsets.all(16),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(inv.customerName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('₹${inv.pendingAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFFEF4444))),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('#${inv.invoiceNo}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(LucideIcons.calendar, size: 14, color: Color(0xFF1B5E20)),
                const SizedBox(width: 4),
                Text(
                  '${L10n.getTranslation('invoicedetails.date', lang)}: ${DateFormat('dd MMM').format(inv.createdAt)}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)),
          child: const Icon(LucideIcons.chevronRight, size: 18, color: Color(0xFF1B5E20)),
        ),
      ),
    );
  }
}
