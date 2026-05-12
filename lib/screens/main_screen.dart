import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/l10n.dart';

class MainScreen extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScreen({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<AuthProvider>(context).languageCode;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: const Color(0xFFE0E4DF),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor: const Color(0xFF1B5E20).withOpacity(0.1),
            labelTextStyle: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.selected)) {
                return const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B5E20),
                );
              }
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (int index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            backgroundColor: Colors.white,
            elevation: 0,
            height: 70,
             destinations: [
              NavigationDestination(
                icon: const Icon(LucideIcons.home, color: Color(0xFF64748B)),
                selectedIcon: const Icon(LucideIcons.home, color: Color(0xFF1B5E20)),
                label: L10n.getTranslation('nav.home', lang),
              ),
              NavigationDestination(
                icon: const Icon(LucideIcons.package, color: Color(0xFF64748B)),
                selectedIcon: const Icon(LucideIcons.package, color: Color(0xFF1B5E20)),
                label: L10n.getTranslation('nav.inventory', lang),
              ),
              NavigationDestination(
                icon: const Icon(LucideIcons.barChart3, color: Color(0xFF64748B)),
                selectedIcon: const Icon(LucideIcons.barChart3, color: Color(0xFF1B5E20)),
                label: L10n.getTranslation('nav.stock', lang),
              ),
              NavigationDestination(
                icon: const Icon(LucideIcons.alertTriangle, color: Color(0xFF64748B)),
                selectedIcon: const Icon(LucideIcons.alertTriangle, color: Color(0xFF1B5E20)),
                label: L10n.getTranslation('nav.expired', lang),
              ),
              NavigationDestination(
                icon: const Icon(LucideIcons.fileText, color: Color(0xFF64748B)),
                selectedIcon: const Icon(LucideIcons.fileText, color: Color(0xFF1B5E20)),
                label: L10n.getTranslation('nav.invoices', lang),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
