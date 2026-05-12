import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../providers/business_provider.dart';
import '../providers/auth_provider.dart';
import '../models/invoice.dart';
import '../utils/l10n.dart';
import '../widgets/shimmer_loading.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Paid', 'Pending', 'Partial', 'Unpaid'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<InvoiceProvider>(context, listen: false).fetchInvoices());
  }

  void _showCollectionDialog(Invoice invoice) {
    final TextEditingController amountCtrl = TextEditingController(text: invoice.pendingAmount.toString());
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Collect Payment', style: TextStyle(fontWeight: FontWeight.w900)),
              Text('Invoice #${invoice.invoiceNo}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pending Balance:', style: TextStyle(color: Colors.grey)),
                  Text('₹${invoice.pendingAmount}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount to Collect',
                  prefixIcon: const Icon(LucideIcons.indianRupee),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: isSaving ? null : () async {
                final amount = double.tryParse(amountCtrl.text) ?? 0;
                if (amount <= 0 || amount > invoice.pendingAmount) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid amount')));
                  return;
                }

                setDialogState(() => isSaving = true);
                final success = await Provider.of<InvoiceProvider>(context, listen: false).collectPayment(invoice.id, amount);
                if (success && mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Payment collected!'), backgroundColor: Color(0xFF1B5E20)));
                } else {
                  setDialogState(() => isSaving = false);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update payment'), backgroundColor: Colors.red));
                }
              },
              child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Collect', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoiceProvider = Provider.of<InvoiceProvider>(context);
    
    final filteredInvoices = invoiceProvider.invoices.where((inv) {
      final matchesSearch = inv.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inv.invoiceNo.toLowerCase().contains(_searchQuery.toLowerCase());
      
      bool matchesFilter = true;
      if (_selectedFilter != 'All') {
        if (_selectedFilter == 'Paid') matchesFilter = inv.pendingAmount <= 0;
        else if (_selectedFilter == 'Pending') matchesFilter = inv.pendingAmount > 0;
        else if (_selectedFilter == 'Unpaid') matchesFilter = inv.paidAmount <= 0;
        else if (_selectedFilter == 'Partial') matchesFilter = inv.paidAmount > 0 && inv.pendingAmount > 0;
      }
      
      return matchesSearch && matchesFilter;
    }).toList();

    // Calculate stats
    double totalSales = 0;
    double pendingCollection = 0;
    for (var inv in invoiceProvider.invoices) {
      totalSales += inv.grandTotal;
      pendingCollection += inv.pendingAmount;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      body: SafeArea(
        child: Column(
          children: [
            // Standard Premium Header
            _buildHeader(),
            
            // Standard Search & Filters
            _buildSearchAndFilters(),
            
            // Stats Section
            _buildStatsSection(totalSales, pendingCollection),
            
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => invoiceProvider.fetchInvoices(),
                child: invoiceProvider.isLoading && invoiceProvider.invoices.isEmpty
                    ? ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: 8,
                        itemBuilder: (context, index) => const ShimmerListTile(),
                      )
                    : filteredInvoices.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: filteredInvoices.length,
                            itemBuilder: (context, index) => _buildInvoiceCard(filteredInvoices[index]),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(L10n.getTranslation('common.app_name', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1.5)),
              Text(L10n.getTranslation('nav.invoices', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
            ],
          ),
          IconButton(
            icon: const Icon(LucideIcons.plus, color: Colors.white, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              padding: const EdgeInsets.all(12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              elevation: 4,
              shadowColor: const Color(0xFF1B5E20).withOpacity(0.4),
            ),
            onPressed: () => context.push('/billing'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              height: 52,
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: L10n.getTranslation('invoices.searchPlaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
                  prefixIcon: const Icon(LucideIcons.search, size: 20, color: Color(0xFF64748B)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: Text(L10n.getTranslation('status.${filter.toLowerCase()}', Provider.of<AuthProvider>(context, listen: false).languageCode), style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Center(
          child: Column(
            children: [
              Icon(LucideIcons.receipt, size: 64, color: const Color(0xFFE2E8F0)),
              const SizedBox(height: 16),
              Text(L10n.getTranslation('invoices.noInvoices', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF1E293B))),
              Text('Try a different search or filter', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsSection(double sales, double pending) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = 'All'),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B5E20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _selectedFilter == 'All' ? Colors.white : Colors.transparent, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L10n.getTranslation('home.todaysSales', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('₹${sales.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = 'Pending'),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _selectedFilter == 'Pending' ? const Color(0xFF1B5E20) : Colors.grey[200]!, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L10n.getTranslation('invoices.pendingCollection', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('₹${pending.toStringAsFixed(0)}', style: const TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(Invoice invoice) {
    final bool isPaid = invoice.pendingAmount <= 0;
    final bool isUnpaid = invoice.paidAmount <= 0;
    final Color statusColor = isPaid ? Colors.green : (isUnpaid ? Colors.red : Colors.orange);
    final String statusLabel = isPaid ? L10n.getTranslation('status.paid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase() : (isUnpaid ? L10n.getTranslation('status.unpaid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase() : L10n.getTranslation('status.partial', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase());

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: () => context.push('/invoices/details/${invoice.id}'),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: statusColor.withOpacity(0.2)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    DateFormat('dd MMM').format(invoice.createdAt),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.grey[100],
                    child: Text(
                      invoice.customerName[0].toUpperCase(),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.customerName,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1E293B)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text('#${invoice.invoiceNo}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${invoice.grandTotal}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1B5E20)),
                      ),
                      if (!isPaid)
                        Text(
                          'Due: ₹${invoice.pendingAmount}',
                          style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
