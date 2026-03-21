import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_notifier.dart';
import '../../core/auth/auth_provider.dart';
import '../../features/notifications/data/notification_repository.dart';

final _drawerUsernameProvider = FutureProvider<String?>((ref) async {
  return ref.read(authServiceProvider).getUsername();
});

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usernameAsync = ref.watch(_drawerUsernameProvider);
    final username = usernameAsync.value ?? '—';
    final initial =
        username.isNotEmpty && username != '—' ? username[0].toUpperCase() : 'O';
    final unreadAsync = ref.watch(unreadCountProvider);
    final unreadCount = unreadAsync.value ?? 0;

    final navItems = [
      (icon: Icons.dashboard_rounded, label: 'Accueil', path: '/'),
      (icon: Icons.folder_rounded, label: 'Projets', path: '/projects'),
      (icon: Icons.description_rounded, label: 'Devis', path: '/quotes'),
      (icon: Icons.receipt_long_rounded, label: 'Factures', path: '/invoices'),
      (icon: Icons.payments_rounded, label: 'Dépenses', path: '/expenses'),
      (icon: Icons.support_agent_rounded, label: 'Support', path: '/tickets'),
    ];

    return Drawer(
      child: SafeArea(
        top: false,
        child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              left: 20,
              right: 20,
              bottom: 24,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A1628), Color(0xFF1A3354)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1677FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.construction_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(height: 14),
                const Text('OTS ERP',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5)),
                const Text('Omni Travaux & Services',
                    style:
                        TextStyle(color: Color(0xFF8AAED4), fontSize: 12)),
              ],
            ),
          ),

          // Profile section
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1677FF),
                  child: Text(initial,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(username,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: Color(0xFF0A1628))),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Utilisateur OTS',
                            style: TextStyle(
                                color: Color(0xFF1677FF),
                                fontSize: 11,
                                fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, indent: 16, endIndent: 16),
          const SizedBox(height: 8),

          // Navigation items — scrollable middle section
          Expanded(
            child: SingleChildScrollView(
              child: Column(children: [
          ...navItems.map((item) {
            final current = GoRouterState.of(context).matchedLocation;
            final selected = item.path == '/'
                ? current == '/'
                : current.startsWith(item.path);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ListTile(
                leading: Icon(item.icon,
                    color: selected
                        ? const Color(0xFF1677FF)
                        : const Color(0xFF5A6A7E),
                    size: 22),
                title: Text(
                  item.label,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF1677FF)
                        : const Color(0xFF0A1628),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
                tileColor: selected ? const Color(0xFFE6F4FF) : null,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16),
                horizontalTitleGap: 12,
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.go(item.path);
                },
              ),
            );
          }),

          // Notifications item
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListTile(
              leading: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.notifications_rounded,
                    color: GoRouterState.of(context).matchedLocation == '/notifications'
                        ? const Color(0xFF1677FF)
                        : const Color(0xFF5A6A7E),
                    size: 22,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF4D4F),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
              title: Text(
                'Notifications',
                style: TextStyle(
                  color: GoRouterState.of(context).matchedLocation == '/notifications'
                      ? const Color(0xFF1677FF)
                      : const Color(0xFF0A1628),
                  fontWeight: GoRouterState.of(context).matchedLocation == '/notifications'
                      ? FontWeight.w700
                      : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
              tileColor: GoRouterState.of(context).matchedLocation == '/notifications'
                  ? const Color(0xFFE6F4FF)
                  : null,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              horizontalTitleGap: 12,
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go('/notifications');
              },
            ),
          ),

          ]),
            ),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),

          // Mon Profil
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListTile(
              leading: const Icon(Icons.person_outline_rounded,
                  color: Color(0xFF5A6A7E), size: 22),
              title: const Text('Mon Profil',
                  style: TextStyle(fontSize: 14, color: Color(0xFF0A1628))),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16),
              horizontalTitleGap: 12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/profile');
              },
            ),
          ),

          // Logout
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded,
                  color: Color(0xFFFF4D4F), size: 22),
              title: const Text('Se déconnecter',
                  style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFFFF4D4F),
                      fontWeight: FontWeight.w600)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16),
              horizontalTitleGap: 12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              onTap: () async {
                // Close drawer first, capture navigator before it unmounts
                final nav = Navigator.of(context);
                final router = GoRouter.of(context);
                nav.pop();
                final confirmed = await showDialog<bool>(
                  context: nav.context,
                  builder: (dialogCtx) => AlertDialog(
                    title: const Text('Déconnexion'),
                    content: const Text(
                        'Voulez-vous vraiment vous déconnecter ?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(false),
                          child: const Text('Annuler')),
                      TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(true),
                        child: const Text('Déconnecter',
                            style: TextStyle(color: Color(0xFFFF4D4F))),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(authNotifierProvider.notifier).logout();
                  router.go('/login');
                }
              },
            ),
          ),

          const SizedBox(height: 8),
          const Text('v1.0.0 • © 2025 OTS',
              style: TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
          const SizedBox(height: 16),
        ],
      ),
      ),
    );
  }
}
