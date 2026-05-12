import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../models/product.dart';
import '../utils/l10n.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'name';
  String _filterStatus = 'All';
  final List<String> _categories = ['All', 'Fertilizer', 'Pesticide', 'Seeds', 'Tools'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<InventoryProvider>(context, listen: false).fetchProducts());
  }

  void _showActionSheet(Product product) {
    final color = _getCategoryColor(product.category);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 24),
            
            // Product Header
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(_getCategoryIcon(product.category), color: color, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                      Text('Stock: ${product.quantity} ${product.unit}', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Restock Button
            _buildActionButton(
              icon: LucideIcons.trendingUp,
              title: 'Restock Product',
              subtitle: 'Add more stock to inventory',
              color: const Color(0xFF1B5E20),
              onTap: () {
                Navigator.pop(context);
                context.push('/products/restock', extra: product);
              },
            ),
            
            const SizedBox(height: 12),
            
            // Edit Button
            _buildActionButton(
              icon: LucideIcons.edit3,
              title: 'Edit Product',
              subtitle: 'Modify product details and pricing',
              color: const Color(0xFF3B82F6),
              onTap: () {
                Navigator.pop(context);
                context.push('/products/edit', extra: product);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(L10n.getTranslation('products.filters', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    IconButton(
                      icon: const Icon(LucideIcons.x),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(L10n.getTranslation('products.sortby', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20), letterSpacing: 1)),
                const SizedBox(height: 12),
                _buildFilterOption(setModalState, L10n.getTranslation('products.alphabetical', Provider.of<AuthProvider>(context, listen: false).languageCode), 'name', LucideIcons.list, _sortBy),
                _buildFilterOption(setModalState, L10n.getTranslation('products.pricelow', Provider.of<AuthProvider>(context, listen: false).languageCode), 'price_low', LucideIcons.trendingUp, _sortBy),
                _buildFilterOption(setModalState, L10n.getTranslation('products.pricehigh', Provider.of<AuthProvider>(context, listen: false).languageCode), 'price_high', LucideIcons.trendingDown, _sortBy),
                _buildFilterOption(setModalState, L10n.getTranslation('products.lowstockfirst', Provider.of<AuthProvider>(context, listen: false).languageCode), 'stock_low', LucideIcons.alertCircle, _sortBy),
                const SizedBox(height: 20),
                Text(L10n.getTranslation('products.status', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20), letterSpacing: 1)),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Expired', 'Low Stock', 'Out of Stock'].map((status) {
                      final isSelected = _filterStatus == status;
                      final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
                      String displayStatus = status;
                      if (status == 'All') displayStatus = L10n.getTranslation('status.all', lang);
                      else if (status == 'Expired') displayStatus = L10n.getTranslation('nav.expired', lang);
                      else if (status == 'Low Stock') displayStatus = L10n.getTranslation('home.lowstock', lang);
                      else if (status == 'Out of Stock') displayStatus = L10n.getTranslation('home.outofstock', lang);
                      
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(displayStatus),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() => _filterStatus = selected ? status : 'All');
                            setState(() {});
                          },
                          selectedColor: const Color(0xFF1B5E20),
                          labelStyle: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B5E20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(L10n.getTranslation('products.apply', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterOption(StateSetter setModalState, String label, String id, IconData icon, String currentSort) {
    final isSelected = currentSort == id;
    return GestureDetector(
      onTap: () {
        setModalState(() => _sortBy = id);
        setState(() {});
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1B5E20).withOpacity(0.1) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF64748B)),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF1E293B))),
            const Spacer(),
            if (isSelected) const Icon(LucideIcons.check, size: 18, color: Color(0xFF1B5E20)),
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Fertilizer': return const Color(0xFF1B5E20);
      case 'Pesticide': return const Color(0xFF9C27B0);
      case 'Seeds': return const Color(0xFFFF9800);
      case 'Tools': return const Color(0xFF607D8B);
      default: return const Color(0xFF64748B);
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Fertilizer': return LucideIcons.sprout;
      case 'Pesticide': return LucideIcons.flaskConical;
      case 'Seeds': return LucideIcons.package;
      case 'Tools': return LucideIcons.hammer;
      default: return LucideIcons.package;
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    
    List<Product> filteredProducts = inventory.products.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'All' || p.category == _selectedCategory;
      
      bool matchesStatus = true;
      if (_filterStatus == 'Low Stock') {
        matchesStatus = p.quantity > 0 && p.quantity <= 10;
      } else if (_filterStatus == 'Out of Stock') {
        matchesStatus = p.quantity <= 0;
      } else if (_filterStatus == 'Expired') {
        if (p.expiryDate == null) {
          matchesStatus = false;
        } else {
          final expiry = DateTime.tryParse(p.expiryDate!);
          matchesStatus = expiry != null && expiry.isBefore(DateTime.now());
        }
      }
      
      return matchesSearch && matchesCategory && matchesStatus;
    }).toList();

    filteredProducts.sort((a, b) {
      if (_sortBy == 'price_low') return a.sellingPrice.compareTo(b.sellingPrice);
      if (_sortBy == 'price_high') return b.sellingPrice.compareTo(a.sellingPrice);
      if (_sortBy == 'stock_low') return a.quantity.compareTo(b.quantity);
      if (_sortBy == 'name') return a.name.compareTo(b.name);
      return 0;
    });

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
              child: inventory.isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20)))
                  : filteredProducts.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: inventory.fetchProducts,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) => _buildProductCard(filteredProducts[index]),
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
              Text(L10n.getTranslation('nav.inventory', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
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
            onPressed: () => context.push('/products/add'),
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
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
                    child: TextField(
                      onChanged: (value) => setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: L10n.getTranslation('products.searchPlaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
                        prefixIcon: const Icon(LucideIcons.search, size: 20, color: Color(0xFF64748B)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _buildFilterButton(),
              ],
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

  Widget _buildFilterButton() {
    return Stack(
      children: [
        Container(
          height: 52,
          width: 52,
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
          child: IconButton(icon: const Icon(LucideIcons.sliders, color: Color(0xFF1B5E20), size: 20), onPressed: _showFilterModal),
        ),
        if (_sortBy != 'name' || _filterStatus != 'All')
          Positioned(top: 8, right: 8, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.package, size: 64, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          Text(L10n.getTranslation('products.noProducts', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF1E293B))),
          Text('Try a different search or category', style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final color = _getCategoryColor(product.category);
    final isLowStock = product.quantity > 0 && product.quantity <= 10;
    
    return GestureDetector(
      onTap: () => _showActionSheet(product),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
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
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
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
                            child: Icon(_getCategoryIcon(product.category), color: color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1E293B)),
                                ),
                                Text(
                                  '${product.sku} • ${product.category}',
                                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₹${product.sellingPrice}',
                                style: const TextStyle(color: Color(0xFF1B5E20), fontWeight: FontWeight.w900, fontSize: 18),
                              ),
                              Text(
                                '/${product.unit}',
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              if (isLowStock)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    L10n.getTranslation('expired.lowStock', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(),
                                    style: const TextStyle(color: Color(0xFFEF4444), fontSize: 10, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              Text(
                                '${L10n.getTranslation('products.stock', Provider.of<AuthProvider>(context, listen: false).languageCode)}: ',
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                              Text(
                                '${product.quantity} ${product.unit}',
                                style: TextStyle(
                                  color: isLowStock ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const Icon(LucideIcons.chevronRight, color: Color(0xFFE0E4DF), size: 20),
                        ],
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
}
