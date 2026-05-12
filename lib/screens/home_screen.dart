import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/business_provider.dart';
import '../models/customer.dart';
import '../utils/l10n.dart';
import '../widgets/shimmer_loading.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<DashboardProvider>(context, listen: false).fetchStats();
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);
    final stats = dashboardProvider.stats;
    final user = authProvider.user;
    final lang = authProvider.languageCode;

    final String shopName = user?['shopName'] ?? user?['shopId']?['name'] ?? L10n.getTranslation('app_name', lang);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F2),
      body: RefreshIndicator(
        onRefresh: () => dashboardProvider.fetchStats(),
        color: const Color(0xFF1B5E20),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Premium Gradient Header
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              elevation: 0,
              backgroundColor: const Color(0xFF1B5E20),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopName.toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(LucideIcons.mapPin, color: Colors.white70, size: 12),
                            const SizedBox(width: 4),
                            Text(user?['shopId']?['address'] ?? user?['address'] ?? (lang == 'hi' ? 'पता' : 'Address'), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(LucideIcons.languages, color: Colors.white, size: 20),
                  onPressed: () {
                    final newLang = lang == 'hi' ? 'en' : 'hi';
                    authProvider.setLanguage(newLang);
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.user, color: Colors.white, size: 20),
                  onPressed: () => context.push('/profile'),
                ),
                const SizedBox(width: 8),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Premium Sales Overview Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [BoxShadow(color: const Color(0xFF1B5E20).withOpacity(0.08), blurRadius: 40, offset: const Offset(0, 20))],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(L10n.getTranslation('home.todaysSales', lang).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.grey[600], letterSpacing: 1)),
                              const SizedBox(height: 4),
                              dashboardProvider.isLoading 
                                ? const ShimmerLoading(width: 80, height: 30)
                                : Text('₹${(stats['todaySales'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
                            ],
                          ),
                          Container(
                            height: 40, width: 1, color: Colors.grey[200],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(L10n.getTranslation('home.allTimeSales', lang).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.grey[600], letterSpacing: 1)),
                              const SizedBox(height: 4),
                              dashboardProvider.isLoading 
                                ? const ShimmerLoading(width: 60, height: 20)
                                : Text('₹${(stats['allTimeSales'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Insight Grid
                    Row(
                      children: [
                        dashboardProvider.isLoading 
                          ? const ShimmerStatCard()
                          : _buildSmallStat(
                              title: L10n.getTranslation('home.todaypending', lang),
                              value: '₹${(stats['todayPending'] ?? 0).toStringAsFixed(0)}',
                              icon: LucideIcons.wallet,
                              color: const Color(0xFFEF4444),
                              onTap: () => context.push('/today-due'),
                            ),
                        const SizedBox(width: 12),
                        dashboardProvider.isLoading 
                          ? const ShimmerStatCard()
                          : _buildSmallStat(
                              title: L10n.getTranslation('products.title', lang),
                              value: '${stats['totalStockItems'] ?? 0}',
                              icon: LucideIcons.package,
                              color: const Color(0xFF3B82F6),
                              onTap: () => context.push('/products'),
                            ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildSmallStat(
                          title: L10n.getTranslation('home.outofstock', lang),
                          value: '${stats['outOfStock'] ?? 0}',
                          icon: LucideIcons.alertCircle,
                          color: const Color(0xFFF59E0B),
                          onTap: () => context.push('/expired'),
                        ),
                        const SizedBox(width: 12),
                        _buildSmallStat(
                          title: L10n.getTranslation('home.lowstock', lang),
                          value: '${stats['lowInventory'] ?? 0}',
                          icon: LucideIcons.barChart,
                          color: const Color(0xFF8B5CF6),
                          onTap: () => context.push('/expired'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Quick Actions
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildCircularAction(LucideIcons.plus, L10n.getTranslation('home.billing', lang), const Color(0xFF1B5E20), () => context.push('/billing')),
                          const SizedBox(width: 16),
                          _buildCircularAction(LucideIcons.userX, L10n.getTranslation('home.defaulters', lang), const Color(0xFFEF4444), () => context.push('/defaulters')),
                          const SizedBox(width: 16),
                          _buildCircularAction(LucideIcons.users, L10n.getTranslation('profile.customers', lang), const Color(0xFF0288D1), () => context.push('/customers')),
                          const SizedBox(width: 16),
                          _buildCircularAction(LucideIcons.truck, L10n.getTranslation('profile.vendors', lang), const Color(0xFF7B1FA2), () => context.push('/vendors')),
                          const SizedBox(width: 16),
                          _buildCircularAction(LucideIcons.box, L10n.getTranslation('home.inventory', lang), const Color(0xFFF57C00), () => context.push('/inventory')),
                          const SizedBox(width: 16),
                          _buildCircularAction(LucideIcons.fileText, L10n.getTranslation('nav.invoices', lang), const Color(0xFF64748B), () => context.push('/invoices')),
                        ],
                      ),
                    ),

                    // Defaulters Alert
                    if (stats['defaultersCount'] != null && stats['defaultersCount'] > 0) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFEE2E2)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(LucideIcons.alertTriangle, color: Color(0xFFEF4444), size: 18),
                                const SizedBox(width: 8),
                                Text('${stats['defaultersCount']} ${L10n.getTranslation('home.defaulters', lang)}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF991B1B))),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => context.push('/defaulters'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(8)),
                                    child: Text(L10n.getTranslation('home.seeall', lang).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 100,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: ((stats['defaultersList'] as List?)?.length ?? 0) > 10 ? 10 : ((stats['defaultersList'] as List?)?.length ?? 0),
                                itemBuilder: (context, index) {
                                  final c = stats['defaultersList'][index];
                                  return _buildMiniDefaulter(c, lang);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Recent Activity Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(L10n.getTranslation('home.recentinvoices', lang).toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey[600], letterSpacing: 1.2)),
                        TextButton(onPressed: () => context.push('/invoices'), child: Text(L10n.getTranslation('home.seeall', lang), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)))),
                      ],
                    ),
                    _buildTransactionList(stats['recentTransactions'] ?? [], lang),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallStat({required String title, required String value, required IconData icon, required Color color, VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    Text(title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey[500]), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 54, height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, spreadRadius: 2)],
            ),
            child: Icon(icon, color: color, size: 24),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF475569))),
      ],
    );
  }

  Widget _buildMiniDefaulter(dynamic c, String lang) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(c['name'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text('₹${(c['pendingBalance'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFEF4444))),
          const Spacer(),
          GestureDetector(
            onTap: () => launchUrl(Uri.parse('tel:${c['mobile']}')),
            child: Row(
              children: [
                const Icon(LucideIcons.phone, size: 10, color: Color(0xFF1B5E20)),
                const SizedBox(width: 4),
                Text(lang == 'hi' ? 'कॉल' : 'CALL', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList(List<dynamic> transactions, String lang) {
    if (transactions.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[100]),
        itemBuilder: (context, index) {
          final inv = transactions[index];
          final status = (inv['paymentStatus'] ?? 'Unpaid').toString().toLowerCase();
          return ListTile(
            onTap: () => context.push('/invoices/details/${inv['_id']}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text(inv['customerName'] ?? 'Walk-in', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            subtitle: Text(DateFormat('dd MMM, hh:mm a').format(DateTime.parse(inv['createdAt']).toLocal()), style: const TextStyle(fontSize: 11)),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₹${(inv['grandTotal'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                if (status != 'unpaid')
                  Text(
                    L10n.getTranslation('status.$status', lang).toUpperCase(),
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: status == 'paid' ? Colors.green : Colors.red),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
