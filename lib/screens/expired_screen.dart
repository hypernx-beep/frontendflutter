import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../models/product.dart';
import '../utils/l10n.dart';

class ExpiredScreen extends StatefulWidget {
  const ExpiredScreen({super.key});

  @override
  State<ExpiredScreen> createState() => _ExpiredScreenState();
}

class _ExpiredScreenState extends State<ExpiredScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Fertilizer', 'Pesticide', 'Seeds', 'Tools'];
  String _selectedFilter = 'All'; // 'All', 'Expired', 'Expiring Soon'

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<InventoryProvider>(context, listen: false).fetchProducts());
  }

  Map<String, dynamic> _getExpiryStatus(String? expiryDateStr) {
    if (expiryDateStr == null || expiryDateStr.isEmpty) {
      return {'status': 'Safe', 'color': const Color(0xFF10B981), 'label': 'Safe'};
    }
    
    try {
      final expiryDate = DateTime.parse(expiryDateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
      final difference = expiry.difference(today).inDays;

      if (difference < 0) {
        return {'status': 'Expired', 'color': const Color(0xFFEF4444), 'label': 'Expired'};
      } else if (difference <= 7) {
        return {'status': 'Expiring Soon', 'color': const Color(0xFFF59E0B), 'label': 'Expiring Soon'};
      }
    } catch (e) {
      // Handle invalid date
    }
    
    return {'status': 'Safe', 'color': const Color(0xFF10B981), 'label': 'Safe'};
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    
    final expiredProducts = inventory.products.where((p) {
      final status = _getExpiryStatus(p.expiryDate)['status'];
      
      bool matchesFilter = true;
      if (_selectedFilter == 'Expired') {
        matchesFilter = status == 'Expired';
      } else if (_selectedFilter == 'Expiring Soon') {
        matchesFilter = status == 'Expiring Soon';
      } else {
        matchesFilter = status == 'Expired' || status == 'Expiring Soon';
      }

      final hasStock = p.quantity > 0;
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'All' || p.category == _selectedCategory;
      return matchesFilter && hasStock && matchesSearch && matchesCategory;
    }).toList();

    // Sort by expiry date
    expiredProducts.sort((a, b) {
      if (a.expiryDate == null) return 1;
      if (b.expiryDate == null) return -1;
      return DateTime.parse(a.expiryDate!).compareTo(DateTime.parse(b.expiryDate!));
    });

    int expiredCount = inventory.products.where((p) => _getExpiryStatus(p.expiryDate)['status'] == 'Expired' && p.quantity > 0).length;
    int expiringSoonCount = inventory.products.where((p) => _getExpiryStatus(p.expiryDate)['status'] == 'Expiring Soon' && p.quantity > 0).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      body: SafeArea(
        child: Column(
          children: [
            // Standard Premium Header
            _buildHeader(),
            
            // Standard Search & Filters
            _buildSearchAndFilters(),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildSummaryCard(
                          L10n.getTranslation('expired.title', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), 
                          expiredCount.toString(), 
                          const Color(0xFFEF4444), 
                          const Color(0xFFFFF5F5),
                          _selectedFilter == 'Expired',
                          () => setState(() => _selectedFilter = _selectedFilter == 'Expired' ? 'All' : 'Expired'),
                        ),
                        const SizedBox(width: 12),
                        _buildSummaryCard(
                          L10n.getTranslation('expired.expiringSoon', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), 
                          expiringSoonCount.toString(), 
                          const Color(0xFFF59E0B), 
                          const Color(0xFFFFFBEB),
                          _selectedFilter == 'Expiring Soon',
                          () => setState(() => _selectedFilter = _selectedFilter == 'Expiring Soon' ? 'All' : 'Expiring Soon'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(LucideIcons.alertCircle, color: Color(0xFFEF4444), size: 20),
                        const SizedBox(width: 8),
                        Text(L10n.getTranslation('expired.attention', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFEF4444), letterSpacing: 1)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (inventory.isLoading)
                      const Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20)))
                    else if (expiredProducts.isEmpty)
                      _buildEmptyState()
                    else
                      ...expiredProducts.map((p) => _buildExpiredProductCard(p)),
                    const SizedBox(height: 80),
                  ],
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
              Text(L10n.getTranslation('nav.expired', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
            ],
          ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, color: Colors.white, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              padding: const EdgeInsets.all(12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              elevation: 4,
              shadowColor: const Color(0xFF1B5E20).withOpacity(0.4),
            ),
            onPressed: () => Provider.of<InventoryProvider>(context, listen: false).fetchProducts(),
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
                  hintText: L10n.getTranslation('expired.searchplaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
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
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedCategory = category),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: Text(L10n.getTranslation('categories.${category.toLowerCase()}', Provider.of<AuthProvider>(context, listen: false).languageCode), style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13)),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            const Icon(LucideIcons.checkCircle2, size: 64, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 16),
            Text(L10n.getTranslation('expired.allgood', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
            Text(L10n.getTranslation('expired.noExpired', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, Color color, Color bg, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: isSelected ? color : bg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? color : color.withOpacity(0.2),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
          ),
          child: Column(
            children: [
              Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: isSelected ? Colors.white : color)),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : color, letterSpacing: 0.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpiredProductCard(Product product) {
    final status = _getExpiryStatus(product.expiryDate);
    final color = status['color'] as Color;
    final label = status['label'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            product.category == 'Pesticide' ? LucideIcons.flaskConical : 
                            product.category == 'Fertilizer' ? LucideIcons.sprout :
                            product.category == 'Tools' ? LucideIcons.hammer : LucideIcons.package,
                            color: color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(product.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              Text(
                                '${product.sku} • ${product.category} • ${product.quantity} ${product.unit}',
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              label.toUpperCase(), 
                              style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (product.quantity > 0)
                              TextButton.icon(
                                onPressed: () => _showClearStockDialog(product),
                                icon: const Icon(LucideIcons.trash2, size: 12, color: Color(0xFFEF4444)),
                                label: const Text('CLEAR', style: TextStyle(color: Color(0xFFEF4444), fontSize: 10, fontWeight: FontWeight.w900)),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  backgroundColor: const Color(0xFFFFF5F5),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            Text(
                              'Exp: ${product.expiryDate != null ? DateFormat('dd/MM/yy').format(DateTime.parse(product.expiryDate!)) : "N/A"}',
                              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearStockDialog(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Stock?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to clear the remaining ${product.quantity} ${product.unit} of ${product.name}? This will set the quantity to 0.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL', style: TextStyle(color: Color(0xFF64748B)))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final inventory = Provider.of<InventoryProvider>(context, listen: false);
              final success = await inventory.updateProduct(product.id, {'quantity': 0});
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Stock cleared for ${product.name}'), backgroundColor: const Color(0xFF1B5E20)),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('CLEAR NOW'),
          ),
        ],
      ),
    );
  }
}
