import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/auth/auth_notifier.dart';
import '../../../core/auth/jwt_service.dart';
import '../../../core/auth/roles_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userInfoProvider);
    final rolesAsync = ref.watch(userRolesProvider);

    final user = userAsync.value;
    final roles = rolesAsync.value ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Mon Profil', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: userAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // ── Avatar card ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 10, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: const Color(0xFF1677FF),
                        child: Text(
                          user?.initials ?? 'U',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ?? '—',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0A1628)),
                            ),
                            if (user?.email != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                user!.email!,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF5A6A7E)),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE6F4FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                roles.any((r) => r.toUpperCase().contains('ADMIN'))
                                    ? 'Administrateur'
                                    : roles.any((r) => r.toUpperCase().contains('MANAGER'))
                                        ? 'Manager'
                                        : 'Utilisateur OTS',
                                style: const TextStyle(color: Color(0xFF1677FF), fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Account info ──────────────────────────────────────
                const _SectionTitle('Compte'),
                if (user?.username != null)
                  _InfoRow(icon: Icons.person_outline, label: 'Identifiant', value: user!.username),
                if (user?.email != null)
                  _InfoRow(icon: Icons.email_outlined, label: 'Email', value: user!.email!),
                if (user?.firstName != null || user?.lastName != null)
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Nom complet',
                    value: [user?.firstName, user?.lastName].where((s) => s != null).join(' '),
                  ),

                const SizedBox(height: 16),

                // ── Roles ─────────────────────────────────────────────
                const _SectionTitle('Permissions'),
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 6, offset: const Offset(0, 1))],
                  ),
                  child: roles.isEmpty
                      ? const Text('Aucun rôle détecté', style: TextStyle(color: Colors.grey, fontSize: 13))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: roles
                              .where((r) => !r.startsWith('default-') && !r.startsWith('offline'))
                              .map((r) {
                            final isAdmin = r.toUpperCase().contains('ADMIN');
                            final isManager = r.toUpperCase().contains('MANAGER');
                            final color = isAdmin
                                ? const Color(0xFFFF4D4F)
                                : isManager
                                    ? const Color(0xFF722ED1)
                                    : const Color(0xFF1677FF);
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withAlpha(20),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: color.withAlpha(60)),
                              ),
                              child: Text(r, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                        ),
                ),

                const SizedBox(height: 16),

                // ── App info ──────────────────────────────────────────
                const _SectionTitle('Application'),
                const _InfoRow(icon: Icons.info_outline, label: 'Version', value: '1.0.0'),
                const _InfoRow(icon: Icons.business, label: 'Entreprise', value: 'Omni Travaux & Services'),

                const SizedBox(height: 24),

                // ── Logout ────────────────────────────────────────────
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Déconnexion'),
                          content: const Text('Voulez-vous vraiment vous déconnecter ?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Déconnecter', style: TextStyle(color: Color(0xFFFF4D4F))),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) {
                        await ref.read(authNotifierProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF4D4F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey, letterSpacing: 0.5)),
      );
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 6, offset: const Offset(0, 1))],
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF1677FF), size: 20),
            const SizedBox(width: 14),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const Spacer(),
            Flexible(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}
