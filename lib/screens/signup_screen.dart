import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _gstController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.go('/login'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: TextButton(
              onPressed: () {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                auth.setLanguage(auth.languageCode == 'hi' ? 'en' : 'hi');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF1B5E20), width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF1B5E20).withOpacity(0.05),
                ),
                child: Text(
                  Provider.of<AuthProvider>(context).languageCode == 'hi' ? 'EN' : 'हिंदी',
                  style: const TextStyle(
                    color: Color(0xFF1B5E20),
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                L10n.getTranslation('auth.signuptitle', Provider.of<AuthProvider>(context, listen: false).languageCode),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), letterSpacing: -1),
              ),
              const SizedBox(height: 8),
              Text(
                L10n.getTranslation('auth.signupsubtitle', Provider.of<AuthProvider>(context, listen: false).languageCode),
                style: const TextStyle(fontSize: 16, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 32),

              // SECTION: Personal Info
              _buildSectionHeader(LucideIcons.user, L10n.getTranslation('auth.personalinfo', Provider.of<AuthProvider>(context, listen: false).languageCode)),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _nameController,
                label: L10n.getTranslation('auth.fullname', Provider.of<AuthProvider>(context, listen: false).languageCode),
                icon: LucideIcons.user,
                validator: (v) => v!.isEmpty ? 'Enter your name' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _mobileController,
                label: L10n.getTranslation('auth.mobilelabel', Provider.of<AuthProvider>(context, listen: false).languageCode),
                icon: LucideIcons.smartphone,
                keyboardType: TextInputType.phone,
                validator: (v) => v!.length < 10 ? 'Enter valid mobile number' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _addressController,
                label: L10n.getTranslation('auth.address', Provider.of<AuthProvider>(context, listen: false).languageCode),
                icon: LucideIcons.mapPin,
                maxLines: 2,
                validator: (v) => v!.length < 5 ? 'Address too short' : null,
              ),

              const SizedBox(height: 32),

              // SECTION: Shop Info
              _buildSectionHeader(LucideIcons.store, L10n.getTranslation('auth.shopinfo', Provider.of<AuthProvider>(context, listen: false).languageCode)),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _shopNameController,
                label: L10n.getTranslation('auth.shopname', Provider.of<AuthProvider>(context, listen: false).languageCode),
                icon: LucideIcons.store,
                validator: (v) => v!.isEmpty ? 'Enter shop name' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _gstController,
                label: L10n.getTranslation('auth.gstlabel', Provider.of<AuthProvider>(context, listen: false).languageCode),
                icon: LucideIcons.hash,
                hint: '15-digit GST number',
              ),

              const SizedBox(height: 32),

              const SizedBox(height: 48),
              
              SizedBox(
                width: double.infinity,
                child: Consumer<AuthProvider>(
                  builder: (context, auth, _) => ElevatedButton(
                    onPressed: auth.isLoading ? null : () async {
                      if (_formKey.currentState!.validate()) {
                        context.push('/otp', extra: {
                          'mobile': _mobileController.text,
                          'fullName': _nameController.text,
                          'shopName': _shopNameController.text,
                          'address': _addressController.text,
                          'gstNumber': _gstController.text,
                        });
                      }
                    },
                    child: auth.isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(L10n.getTranslation('auth.createaccountbutton', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(L10n.getTranslation('auth.alreadyhaveaccount', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: Text(L10n.getTranslation('auth.loginLink', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Color(0xFF1B5E20), fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: const Color(0xFF1B5E20).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 18, color: const Color(0xFF1B5E20)),
        ),
        const SizedBox(width: 12),
        Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1B5E20), letterSpacing: 1)),
        const SizedBox(width: 12),
        Expanded(child: Divider(color: Colors.grey[300])),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      style: const TextStyle(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
        alignLabelWithHint: true,
      ),
      validator: validator,
    );
  }
}
