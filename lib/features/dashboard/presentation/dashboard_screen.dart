import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../shared/widgets/app_drawer.dart';

final dashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.read(apiClientProvider);
  try {
    final response = await api.get('/dashboard/metrics');
    return response.data as Map<String, dynamic>;
  } catch (_) {
    return {};
  }
});

final _usernameProvider = FutureProvider<String?>((ref) async {
  return ref.read(authServiceProvider).getUsername();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(dashboardProvider);
    final usernameAsync = ref.watch(_usernameProvider);
    final username = usernameAsync.value ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardProvider);
          await ref.read(dashboardProvider.future);
        },
        child: CustomScrollView(
          slivers: [
            // Hero header
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0A1628), Color(0xFF1A3354)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 24, right: 24, bottom: 28,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Builder(
                      builder: (ctx) => GestureDetector(
                        onTap: () => Scaffold.of(ctx).openDrawer(),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withAlpha(50)),
                          ),
                          child: const Icon(Icons.menu_rounded,
                              color: Colors.white, size: 22),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour${username.isNotEmpty ? ", $username" : ""} \u{1F44B}',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _todayLabel(),
                          style: const TextStyle(color: Color(0xFF8AAED4), fontSize: 14),
                        ),
                      ],
                    )),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => context.push('/profile'),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withAlpha(50)),
                        ),
                        child: const Icon(Icons.person_outline, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // KPI grid
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverToBoxAdapter(
                child: metrics.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (data) => Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _KpiCard(
                            label: 'Chiffre d\'affaires',
                            value: _fmt(data['totalRevenue']),
                            icon: Icons.trending_up_rounded,
                            color: const Color(0xFF52C41A),
                            bgColor: const Color(0xFFF6FFED),
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _KpiCard(
                            label: 'En attente',
                            value: _fmt(data['totalPending']),
                            icon: Icons.schedule_rounded,
                            color: const Color(0xFFFA8C16),
                            bgColor: const Color(0xFFFFF7E6),
                          )),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _KpiCard(
                            label: 'En retard',
                            value: _fmt(data['totalOverdue']),
                            icon: Icons.warning_rounded,
                            color: const Color(0xFFFF4D4F),
                            bgColor: const Color(0xFFFFF1F0),
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _KpiCard(
                            label: 'Dépenses',
                            value: _fmt(data['totalExpenses']),
                            icon: Icons.receipt_long_rounded,
                            color: const Color(0xFF1677FF),
                            bgColor: const Color(0xFFE6F4FF),
                          )),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Quick access
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Accès rapide', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0A1628))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _QuickAction(icon: Icons.folder_outlined, label: 'Projets', color: const Color(0xFF1677FF), onTap: () => context.go('/projects'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.description_outlined, label: 'Devis', color: const Color(0xFF722ED1), onTap: () => context.go('/quotes'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.receipt_outlined, label: 'Factures', color: const Color(0xFF13C2C2), onTap: () => context.go('/invoices'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.payments_outlined, label: 'Dépenses', color: const Color(0xFFFA8C16), onTap: () => context.go('/expenses'))),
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

  String _todayLabel() {
    final now = DateTime.now();
    const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'];
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return '${days[now.weekday - 1]} ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  String _fmt(dynamic value) {
    if (value == null) return '—';
    final n = (value as num).toDouble();
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k DH';
    return '${n.toStringAsFixed(0)} DH';
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bgColor;
  const _KpiCard({required this.label, required this.value, required this.icon, required this.color, required this.bgColor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      );
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}
