import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/business_provider.dart';
import '../providers/stock_provider.dart';
import '../utils/l10n.dart';
import '../widgets/premium_dialog.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FDF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.pop(),
        ),
        title: Text(
          L10n.getTranslation('profile.title', authProvider.languageCode),
          style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w900),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Profile Header
            Center(
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B5E20).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.store, size: 50, color: Color(0xFF1B5E20)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?['shopName'] ?? user?['shopId']?['name'] ?? 'Your Shop',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                  ),
                  Text(
                    user?['mobile'] ?? 'No Mobile',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Settings Sections
            _buildSection(
              context,
              L10n.getTranslation('profile.settingsShop', authProvider.languageCode).toUpperCase(),
              [
                _buildProfileItem(LucideIcons.user, L10n.getTranslation('profile.editAddress', authProvider.languageCode), L10n.getTranslation('profile.editAddressSubtitle', authProvider.languageCode), () {
                  _showEditShopModal(context, authProvider);
                }),
              ],
            ),

            _buildSection(
              context,
              L10n.getTranslation('profile.businessDirectory', authProvider.languageCode).toUpperCase(),
              [
                _buildProfileItem(LucideIcons.users, L10n.getTranslation('profile.customers', authProvider.languageCode), L10n.getTranslation('profile.customersSubtitle', authProvider.languageCode), () => context.push('/customers')),
                _buildProfileItem(LucideIcons.truck, L10n.getTranslation('profile.vendors', authProvider.languageCode), L10n.getTranslation('profile.vendorsSubtitle', authProvider.languageCode), () => context.push('/vendors')),
                _buildProfileItem(LucideIcons.alertCircle, L10n.getTranslation('home.defaulters', authProvider.languageCode), authProvider.languageCode == 'hi' ? 'बकाया और ओवरड्यू वाले ग्राहकों की सूची' : 'List of customers with overdue pending payments', () => context.push('/defaulters')),
              ],
            ),

            const SizedBox(height: 24),

            _buildSection(
              context,
              'PRIVACY & SECURITY',
              [
                _buildProfileItem(
                  LucideIcons.shieldCheck,
                  'Security & Privacy',
                  'Password, data export, and account deletion',
                  () => context.push('/security-settings'),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // Logout Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ElevatedButton(
                onPressed: () {
                  _clearAllData(context);
                  authProvider.logout();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9),
                  foregroundColor: const Color(0xFFEF4444),
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.logOut, size: 20),
                    const SizedBox(width: 8),
                    Text(L10n.getTranslation('profile.logout', authProvider.languageCode).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showEditShopModal(BuildContext context, AuthProvider authProvider) {
    final nameCtrl = TextEditingController(text: authProvider.user?['shopName'] ?? authProvider.user?['shopId']?['name'] ?? '');
    final gstCtrl = TextEditingController(text: authProvider.user?['gstNumber'] ?? authProvider.user?['shopId']?['gstNumber'] ?? '');
    final addressCtrl = TextEditingController(text: authProvider.user?['address'] ?? authProvider.user?['shopId']?['address'] ?? '');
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(L10n.getTranslation('profile.editAddress', authProvider.languageCode), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(LucideIcons.x, size: 20)),
                  ],
                ),
                const SizedBox(height: 24),
                Text(L10n.getTranslation('profile.shopName', authProvider.languageCode), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: 'Enter shop name',
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('GST Number', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                TextField(
                  controller: gstCtrl,
                  decoration: InputDecoration(
                    hintText: 'Enter GST number',
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                Text(L10n.getTranslation('common.notes', authProvider.languageCode), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Enter shop address',
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      setModalState(() => isSaving = true);
                      final success = await authProvider.updateShopDetails({
                        'name': nameCtrl.text.trim(),
                        'gstNumber': gstCtrl.text.trim(),
                        'address': addressCtrl.text.trim(),
                      });
                      if (success && context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shop details updated successfully!'), backgroundColor: Color(0xFF1B5E20)));
                      } else {
                        setModalState(() => isSaving = false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B5E20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('UPDATE DETAILS', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }


  void _clearAllData(BuildContext context) {
    Provider.of<InventoryProvider>(context, listen: false).clear();
    Provider.of<DashboardProvider>(context, listen: false).clear();
    Provider.of<CustomerProvider>(context, listen: false).clear();
    Provider.of<VendorProvider>(context, listen: false).clear();
    Provider.of<InvoiceProvider>(context, listen: false).clear();
    Provider.of<StockProvider>(context, listen: false).clear();
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            title,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 1.5),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  Widget _buildProfileItem(IconData icon, String title, String subtitle, VoidCallback onTap, {Color? color}) {
    final primaryColor = color ?? const Color(0xFF1E293B);
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: primaryColor),
      ),
      title: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryColor)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      trailing: const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFFE2E8F0)),
    );
  }

  void _showDeleteConfirmation(BuildContext context, AuthProvider authProvider) {
    final lang = authProvider.languageCode;
    showDialog(
      context: context,
      builder: (context) => PremiumDialog(
        title: L10n.getTranslation('profile.deleteaccounttitle', lang),
        message: L10n.getTranslation('profile.deleteaccountmsg', lang),
        confirmText: L10n.getTranslation('profile.deleteaccountbtn', lang),
        onConfirm: () async {
          _clearAllData(context);
          final success = await authProvider.deleteAccount();
          if (success && context.mounted) {
            _showSuccessDeletionDialog(context);
          } else if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('common.error', lang)), backgroundColor: Colors.red));
          }
        },
      ),
    );
  }

  void _showSuccessDeletionDialog(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SuccessDialog(
        title: L10n.getTranslation('profile.deletedsuccesstitle', lang),
        message: L10n.getTranslation('profile.deletedsuccessmsg', lang),
        buttonText: L10n.getTranslation('profile.goodbye', lang),
        onPressed: () {
          Provider.of<AuthProvider>(context, listen: false).logout();
        },
      ),
    );
  }
}
