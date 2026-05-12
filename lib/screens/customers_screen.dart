import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../providers/business_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import 'package:krishi_seva/models/customer.dart';
import '../utils/l10n.dart';
import '../widgets/shimmer_loading.dart';

class CustomersScreen extends StatefulWidget {
  final String? filter;
  const CustomersScreen({super.key, this.filter});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<CustomerProvider>(context, listen: false).fetchCustomers());
  }

  @override
  Widget build(BuildContext context) {
    final customerProvider = Provider.of<CustomerProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);
    final defaulterIds = (dashboardProvider.stats['defaultersList'] as List<dynamic>? ?? [])
        .map((d) => (d['_id'] ?? d['id'])?.toString())
        .toSet();
    
    final filteredCustomers = customerProvider.customers.where((c) {
      final matchesSearch = c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.mobile.contains(_searchQuery);
      
      if (widget.filter == 'defaulters') {
        return matchesSearch && defaulterIds.contains(c.id);
      }
      return matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KRISHI SEVA',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1),
            ),
            Text(
              L10n.getTranslation('profile.customers', Provider.of<AuthProvider>(context, listen: false).languageCode),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus, color: Colors.white),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _showAddCustomerDialog(context),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: L10n.getTranslation('customers.searchPlaceholder', Provider.of<AuthProvider>(context, listen: false).languageCode),
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
          ),

          Expanded(
            child: customerProvider.isLoading
                ? ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: 6,
                    itemBuilder: (context, index) => const ShimmerListTile(),
                  )
                : filteredCustomers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(LucideIcons.user, size: 60, color: Color(0xFFE0E4DF)),
                            const SizedBox(height: 15),
                            const Text('No customers found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                            const SizedBox(height: 8),
                            const Text('Try adding a new customer or changing search', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B))),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: customerProvider.fetchCustomers,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: filteredCustomers.length,
                          itemBuilder: (context, index) {
                            final customer = filteredCustomers[index];
                            return _buildCustomerCard(customer, index);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(Customer customer, int index) {
    final List<Color> avatarColors = [const Color(0xFFFF6B6B), const Color(0xFF4D96FF), const Color(0xFF6BCB77), const Color(0xFFFFD93D), const Color(0xFF92A9BD)];
    final Color avatarColor = avatarColors[index % avatarColors.length];
    final double balance = customer.pendingBalance;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: avatarColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Text(
                  customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                  style: TextStyle(color: avatarColor, fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                    ),
                    Text(
                      customer.mobile,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => launchUrl(Uri.parse('tel:${customer.mobile}')),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(LucideIcons.phone, color: Color(0xFF1B5E20), size: 18),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showEditCustomerDialog(context, customer),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(LucideIcons.edit2, color: Color(0xFF64748B), size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L10n.getTranslation('customers.balance', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                    Text(
                      '₹${balance.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: balance > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: balance > 0 ? const Color(0xFFFFF5F5) : const Color(0xFFE9F7EF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    balance > 0 ? L10n.getTranslation('status.unpaid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase() : L10n.getTranslation('status.paid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(),
                    style: TextStyle(color: balance > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InkWell(
                onTap: () {
                  // Standard navigation without state change to avoid MouseTracker errors
                  context.push('/customers/ledger/${customer.id}');
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B5E20),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: const Color(0xFF1B5E20).withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(L10n.getTranslation('customers.viewledger', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      const Icon(LucideIcons.arrowRight, color: Colors.white, size: 14),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(L10n.getTranslation('customers.addNew', Provider.of<AuthProvider>(context, listen: false).languageCode)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.fullname', Provider.of<AuthProvider>(context, listen: false).languageCode)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.mobilenumber', Provider.of<AuthProvider>(context, listen: false).languageCode)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.billingaddress', Provider.of<AuthProvider>(context, listen: false).languageCode)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
            ElevatedButton(
              onPressed: isSaving ? null : () async {
                if (nameCtrl.text.isEmpty || mobileCtrl.text.length < 10) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter valid details')));
                  return;
                }
                setDialogState(() => isSaving = true);
                final success = await Provider.of<CustomerProvider>(context, listen: false).addCustomer({
                  'name': nameCtrl.text,
                  'mobile': mobileCtrl.text,
                  'billingAddress': addressCtrl.text,
                });
                
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Customer added successfully'), backgroundColor: Color(0xFF1B5E20)));
                } else {
                  setDialogState(() => isSaving = false);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to add customer'), backgroundColor: Colors.red));
                }
              },
              child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCustomerDialog(BuildContext context, Customer customer) {
    final nameCtrl = TextEditingController(text: customer.name);
    final mobileCtrl = TextEditingController(text: customer.mobile);
    final addressCtrl = TextEditingController(text: customer.billingAddress ?? '');
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(lang == 'hi' ? 'ग्राहक जानकारी बदलें' : 'Edit Customer Info'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.fullname', lang)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.mobilenumber', lang)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  decoration: InputDecoration(hintText: L10n.getTranslation('createinvoice.billingaddress', lang)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(L10n.getTranslation('common.cancel', lang).toUpperCase())),
            ElevatedButton(
              onPressed: isSaving ? null : () async {
                if (nameCtrl.text.isEmpty || mobileCtrl.text.length < 10) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('createinvoice.missinginfomsg', lang))));
                  return;
                }
                setDialogState(() => isSaving = true);
                final success = await Provider.of<CustomerProvider>(context, listen: false).updateCustomer(customer.id, {
                  'name': nameCtrl.text,
                  'mobile': mobileCtrl.text,
                  'address': addressCtrl.text,
                });
                
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('common.success', lang)), backgroundColor: const Color(0xFF1B5E20)));
                } else {
                  setDialogState(() => isSaving = false);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('common.error', lang)), backgroundColor: Colors.red));
                }
              },
              child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(L10n.getTranslation('common.save', lang).toUpperCase()),
            ),
          ],
        ),
      ),
    );
  }
}
