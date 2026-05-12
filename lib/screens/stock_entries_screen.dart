import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';

class StockEntriesScreen extends StatefulWidget {
  const StockEntriesScreen({super.key});

  @override
  State<StockEntriesScreen> createState() => _StockEntriesScreenState();
}

class _StockEntriesScreenState extends State<StockEntriesScreen> {
  String _activeTab = 'All';
  String _searchQuery = '';
  final List<String> _tabs = ['All', 'Pending', 'Transit', 'Done'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => Provider.of<InventoryProvider>(context, listen: false).fetchStockEntries());
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final entries = (inventory.stockEntries).where((e) {
      bool matchesTab = _activeTab == 'All';
      if (_activeTab == 'Pending') matchesTab = e['status'] == 'Pending';
      if (_activeTab == 'Transit') matchesTab = e['status'] == 'Transit' || e['status'] == 'In Transit';
      if (_activeTab == 'Done') matchesTab = e['status'] == 'Delivered' || e['status'] == 'Done';
      if (_activeTab == 'Unpaid') matchesTab = e['paymentStatus'] == 'Unpaid' || e['paymentStatus'] == 'Partial';
      
      final matchesSearch = (e['invoiceNo'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) || 
                           (e['supplierName'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesTab && matchesSearch;
    }).toList();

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
            _buildStats(inventory.stockTotals),
            
            Expanded(
              child: inventory.isLoading && entries.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20)))
                  : RefreshIndicator(
                      onRefresh: () => inventory.fetchStockEntries(),
                      child: entries.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              itemCount: entries.length,
                              itemBuilder: (context, index) => _buildStockCard(entries[index], index),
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
              Text(L10n.getTranslation('nav.stock_log', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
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
            onPressed: () => context.push('/add-stock'),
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
                  hintText: L10n.getTranslation('stocklog.searchplaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
                  prefixIcon: const Icon(LucideIcons.search, size: 20, color: Color(0xFF64748B)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          if (_activeTab != 'Unpaid')
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _tabs.length,
                itemBuilder: (context, index) {
                  final tab = _tabs[index];
                  final isSelected = _activeTab == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = tab),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFE2E8F0)),
                        ),
                        alignment: Alignment.center,
                        child: Text(L10n.getTranslation('status.${tab.toLowerCase()}', Provider.of<AuthProvider>(context, listen: false).languageCode), style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13)),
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

  Widget _buildTabChip(String tab) {
    final isSelected = _activeTab == tab;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = tab),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFEDF2F7), width: isSelected ? 2 : 1),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF1B5E20).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
        ),
        child: Text(tab, style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.w500)),
      ),
    );
  }

  Widget _buildStats(Map<String, dynamic> totals) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(child: _buildStatCard(L10n.getTranslation('stocklog.totalpurchase', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${totals['totalPurchase'] ?? 0}', const Color(0xFF1B5E20), LucideIcons.arrowDownLeft, isActive: _activeTab == 'All', onTap: () => setState(() => _activeTab = 'All'))),
          const SizedBox(width: 10),
          Expanded(child: _buildStatCard(L10n.getTranslation('stocklog.pendingpayment', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${totals['totalUnpaid'] ?? 0}', Colors.white, LucideIcons.clock, textColor: const Color(0xFFC62828), iconBg: const Color(0xFFFFF3E0), iconColor: const Color(0xFFEF6C00), isActive: _activeTab == 'Unpaid', onTap: () => setState(() => _activeTab = 'Unpaid'))),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color bg, IconData icon, {Color textColor = Colors.white, Color? iconBg, Color iconColor = Colors.white, VoidCallback? onTap, bool isActive = false}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive 
                ? (bg == Colors.white ? const Color(0xFFC62828) : Colors.white)
                : (bg == Colors.white ? const Color(0xFFF1F5F9) : Colors.transparent),
              width: isActive ? 2 : 1,
            ),
            boxShadow: [
              if (isActive) BoxShadow(color: (bg == Colors.white ? const Color(0xFFC62828) : bg).withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: iconBg ?? Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: bg == Colors.white ? const Color(0xFF64748B) : Colors.white.withOpacity(0.8))),
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStockCard(dynamic entry, int index) {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    final status = entry['status'] ?? 'Pending';
    final config = _getStatusConfig(status);
    final color = [Colors.red, Colors.blue, Colors.green, Colors.orange, Colors.purple][index % 5];

    return InkWell(
      onTap: () => context.push('/inventory/stock-details', extra: entry),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(width: 6, decoration: BoxDecoration(color: config['color'], borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)))),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                                child: Center(child: Text(entry['supplierName']?[0] ?? 'V', style: TextStyle(color: color, fontWeight: FontWeight.bold))),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry['supplierName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1E293B))),
                                  Text('${entry['invoiceNo']} • ${DateFormat('dd/MM/yyyy').format(DateTime.parse(entry['date'] ?? DateTime.now().toString()))}', style: const TextStyle(fontSize: 9, color: Color(0xFF64748B))),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: config['bg'], borderRadius: BorderRadius.circular(4)),
                            child: Row(
                              children: [
                                Icon(config['icon'], size: 10, color: config['color']),
                                const SizedBox(width: 4),
                                Text(L10n.getTranslation('status.${status.toLowerCase()}', lang).toUpperCase(), style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: config['color'])),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: Color(0xFFF1F5F9))),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(L10n.getTranslation('stocklog.totalamount', lang).toUpperCase(), style: const TextStyle(fontSize: 8, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                              Text('₹${NumberFormat('#,##,###').format(double.tryParse(entry['totalAmount'].toString()) ?? 0)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: entry['paymentStatus'] == 'Paid' ? const Color(0xFFE9F7EF) : const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(4)),
                            child: Text(L10n.getTranslation('status.${(entry['paymentStatus'] ?? 'unpaid').toLowerCase()}', lang), style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: entry['paymentStatus'] == 'Paid' ? const Color(0xFF27AE60) : const Color(0xFFEB5757))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: (entry['items'] as List? ?? []).take(3).map<Widget>((item) => Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(6), border: Border.all(color: color.withOpacity(0.2))),
                          child: Text(item['productName'] ?? '', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: color)),
                        )).toList()..add(
                          (entry['items'] as List? ?? []).length > 3 
                            ? Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)), child: Text('+${(entry['items'] as List).length - 3} ${L10n.getTranslation('stocklog.more', lang)}', style: const TextStyle(fontSize: 8, color: Color(0xFF64748B))))
                            : const SizedBox()
                        ),
                      ),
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

  Map<String, dynamic> _getStatusConfig(String status) {
    switch (status) {
      case 'Delivered':
      case 'Done': return {'color': const Color(0xFF27AE60), 'icon': LucideIcons.checkCircle, 'bg': const Color(0xFFE9F7EF)};
      case 'Transit':
      case 'In Transit': return {'color': const Color(0xFF2F80ED), 'icon': LucideIcons.truck, 'bg': const Color(0xFFEBF2FC)};
      case 'Pending': return {'color': const Color(0xFFF2994A), 'icon': LucideIcons.clock, 'bg': const Color(0xFFFEF5ED)};
      default: return {'color': const Color(0xFF828282), 'icon': LucideIcons.alertCircle, 'bg': const Color(0xFFF2F2F2)};
    }
  }

  Widget _buildEmptyState() {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.alertCircle, size: 48, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text(L10n.getTranslation('stocklog.noentries', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
          Text(L10n.getTranslation('stocklog.emptydb', lang), style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }
}

extension NumberFormatting on num {
  String toLocaleString() {
    return NumberFormat('#,##,###').format(this);
  }
}
