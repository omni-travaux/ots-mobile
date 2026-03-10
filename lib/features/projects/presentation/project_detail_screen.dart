import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/project_repository.dart';
import '../../../core/models/project.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../core/auth/roles_service.dart';

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final int projectId;
  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _quotesLoaded = false;
  bool _expensesLoaded = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging) return;
    if (_tabController.index == 1 && !_quotesLoaded) {
      setState(() => _quotesLoaded = true);
    }
    if (_tabController.index == 2 && !_expensesLoaded) {
      setState(() => _expensesLoaded = true);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final isManagerAsync = ref.watch(isManagerProvider);

    return projects.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF0F4F8),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: Center(child: Text('Erreur: $e')),
      ),
      data: (list) {
        final project = list.where((p) => p.id == widget.projectId).firstOrNull;

        if (project == null) {
          return Scaffold(
            backgroundColor: const Color(0xFFF0F4F8),
            appBar: AppBar(
                title: const Text('Projet'),
                backgroundColor: Colors.white,
                elevation: 0),
            body: const Center(child: Text('Projet introuvable')),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF0F4F8),
          drawer: const AppDrawer(),
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: _HeroHeader(project: project),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabController,
                    labelColor: const Color(0xFF1677FF),
                    unselectedLabelColor: const Color(0xFF8A9BB0),
                    indicatorColor: const Color(0xFF1677FF),
                    indicatorWeight: 2.5,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                    unselectedLabelStyle:
                        const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
                    tabs: const [
                      Tab(text: 'Vue générale'),
                      Tab(text: 'Devis & Factures'),
                      Tab(text: 'Dépenses'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _OverviewTab(project: project),
                _QuotesInvoicesTab(
                  projectId: widget.projectId,
                  loaded: _quotesLoaded,
                ),
                _ExpensesTab(
                  projectId: widget.projectId,
                  project: project,
                  loaded: _expensesLoaded,
                  isManager: isManagerAsync.value == true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────
// Hero Header
// ──────────────────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  final Project project;
  const _HeroHeader({required this.project});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1628), Color(0xFF1A3354)],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
        ),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 8,
          left: 20,
          right: 20,
          bottom: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Back button
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(25),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.folder_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(project.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          StatusBadge(status: project.status),
                          if (project.clientName != null) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.person_outline,
                                color: Color(0xFF8AAED4), size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(project.clientName!,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Color(0xFF8AAED4), fontSize: 13)),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

// ──────────────────────────────────────────────────────────
// Tab Bar Delegate
// ──────────────────────────────────────────────────────────
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      Container(
        color: Colors.white,
        child: tabBar,
      );

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) => false;
}

// ──────────────────────────────────────────────────────────
// Tab 1 — Vue générale
// ──────────────────────────────────────────────────────────
class _OverviewTab extends StatelessWidget {
  final Project project;
  const _OverviewTab({required this.project});

  String _fmtBudget(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k DH';
    return '${n.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Client + Budget row
          if (project.clientName != null || project.budget != null)
            Row(
              children: [
                if (project.clientName != null)
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.person_rounded,
                      label: 'Client',
                      value: project.clientName!,
                      color: const Color(0xFF1677FF),
                      bg: const Color(0xFFE6F4FF),
                    ),
                  ),
                if (project.clientName != null && project.budget != null)
                  const SizedBox(width: 12),
                if (project.budget != null)
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Budget',
                      value: _fmtBudget(project.budget!),
                      color: const Color(0xFF52C41A),
                      bg: const Color(0xFFF6FFED),
                    ),
                  ),
              ],
            ),

          // Dates row
          if (project.startDate != null || project.endDate != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (project.startDate != null)
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.play_circle_outline_rounded,
                      label: 'Début',
                      value: project.startDate!,
                      color: const Color(0xFF13C2C2),
                      bg: const Color(0xFFE6FFFB),
                    ),
                  ),
                if (project.startDate != null && project.endDate != null)
                  const SizedBox(width: 12),
                if (project.endDate != null)
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.flag_rounded,
                      label: 'Fin prévue',
                      value: project.endDate!,
                      color: const Color(0xFFFA8C16),
                      bg: const Color(0xFFFFF7E6),
                    ),
                  ),
              ],
            ),
          ],

          // Description
          if (project.description != null &&
              project.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.notes_rounded,
                          color: Color(0xFF8A9BB0), size: 18),
                      SizedBox(width: 8),
                      Text('Description',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A9BB0))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(project.description!,
                      style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF3D4A5C),
                          height: 1.5)),
                ],
              ),
            ),
          ],
        ],
      );
}

// ──────────────────────────────────────────────────────────
// Tab 2 — Devis & Factures
// ──────────────────────────────────────────────────────────
class _QuotesInvoicesTab extends ConsumerWidget {
  final int projectId;
  final bool loaded;
  const _QuotesInvoicesTab({required this.projectId, required this.loaded});

  String _fmt(dynamic n) {
    if (n == null) return '—';
    final v = (n as num).toDouble();
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M DH';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k DH';
    return '${v.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!loaded) {
      // Trigger first load when tab becomes visible
      WidgetsBinding.instance.addPostFrameCallback((_) {});
      return const Center(child: CircularProgressIndicator());
    }

    final quotesAsync = ref.watch(projectQuotesProvider(projectId));
    final invoicesAsync = ref.watch(projectInvoicesProvider(projectId));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Quotes section
        const _SectionTitle(title: 'Devis', icon: Icons.description_rounded, color: Color(0xFF722ED1)),
        const SizedBox(height: 8),
        quotesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Erreur: $e',
              style: const TextStyle(color: Color(0xFFFF4D4F))),
          data: (quotes) => quotes.isEmpty
              ? _EmptySection(label: 'Aucun devis pour ce projet')
              : Column(
                  children: quotes
                      .map((q) => _DocumentRow(
                            number: q['number']?.toString() ?? '—',
                            subtitle: q['subject']?.toString() ?? '',
                            amount: _fmt(q['totalTtc']),
                            status: q['status']?.toString() ?? '',
                            icon: Icons.description_rounded,
                            color: const Color(0xFF722ED1),
                            bg: const Color(0xFFF3EEFF),
                            onTap: () =>
                                context.push('/quotes/${q['id']}'),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 20),

        // Invoices section
        const _SectionTitle(title: 'Factures', icon: Icons.receipt_long_rounded, color: Color(0xFF13C2C2)),
        const SizedBox(height: 8),
        invoicesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Erreur: $e',
              style: const TextStyle(color: Color(0xFFFF4D4F))),
          data: (invoices) => invoices.isEmpty
              ? _EmptySection(label: 'Aucune facture pour ce projet')
              : Column(
                  children: invoices
                      .map((inv) => _DocumentRow(
                            number: inv['number']?.toString() ?? '—',
                            subtitle: inv['clientName']?.toString() ?? '',
                            amount: _fmt(inv['totalTtc']),
                            status: inv['status']?.toString() ?? '',
                            icon: Icons.receipt_long_rounded,
                            color: const Color(0xFF13C2C2),
                            bg: const Color(0xFFE6FFFB),
                            onTap: () =>
                                context.push('/invoices/${inv['id']}'),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────
// Tab 3 — Dépenses
// ──────────────────────────────────────────────────────────
const _categoryMeta = {
  'MATERIAUX':
      (label: 'Matériaux', icon: Icons.inventory_2_rounded, color: Color(0xFF1677FF), bg: Color(0xFFE6F4FF)),
  'MAIN_OEUVRE':
      (label: 'Main d\'œuvre', icon: Icons.people_rounded, color: Color(0xFF722ED1), bg: Color(0xFFF3EEFF)),
  'MATERIEL':
      (label: 'Matériel', icon: Icons.construction_rounded, color: Color(0xFFFA8C16), bg: Color(0xFFFFF7E6)),
  'TRANSPORT':
      (label: 'Transport', icon: Icons.local_shipping_rounded, color: Color(0xFF13C2C2), bg: Color(0xFFE6FFFB)),
  'SOUS_TRAITANCE':
      (label: 'Sous-trait.', icon: Icons.handshake_rounded, color: Color(0xFF52C41A), bg: Color(0xFFF6FFED)),
  'AUTRE':
      (label: 'Autre', icon: Icons.receipt_rounded, color: Color(0xFF8A9BB0), bg: Color(0xFFF0F4F8)),
};

class _ExpensesTab extends ConsumerWidget {
  final int projectId;
  final Project project;
  final bool loaded;
  final bool isManager;
  const _ExpensesTab({
    required this.projectId,
    required this.project,
    required this.loaded,
    required this.isManager,
  });

  String _fmt(dynamic n) {
    if (n == null) return '—';
    final v = (n as num).toDouble();
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M DH';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k DH';
    return '${v.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final expensesAsync = ref.watch(projectExpensesProvider(projectId));

    return expensesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
          child: Text('Erreur: $e',
              style: const TextStyle(color: Color(0xFFFF4D4F)))),
      data: (expenses) {
        final total = expenses.fold<double>(
            0.0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0.0));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Budget progress bar
            if (project.budget != null && project.budget! > 0) ...[
              _BudgetProgressCard(
                  totalExpenses: total, budget: project.budget!),
              const SizedBox(height: 16),
            ],

            // Add expense button (manager only)
            if (isManager)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/expenses/add'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Ajouter une dépense'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFA8C16),
                    side: const BorderSide(color: Color(0xFFFA8C16)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),

            if (expenses.isEmpty)
              _EmptySection(label: 'Aucune dépense pour ce projet')
            else
              ...expenses.map((e) {
                final cat = e['category']?.toString() ?? 'AUTRE';
                final meta = _categoryMeta[cat] ??
                    (
                      label: cat,
                      icon: Icons.receipt_rounded,
                      color: const Color(0xFF8A9BB0),
                      bg: const Color(0xFFF0F4F8)
                    );
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withAlpha(10),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: meta.bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(meta.icon, color: meta.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e['description']?.toString() ?? '—',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: Color(0xFF0A1628))),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: meta.bg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(meta.label,
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: meta.color,
                                          fontWeight: FontWeight.w500)),
                                ),
                                const SizedBox(width: 8),
                                Text(e['date']?.toString() ?? '',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9BB0))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(_fmt(e['amount']),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF0A1628))),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────
// Budget Progress Card
// ──────────────────────────────────────────────────────────
class _BudgetProgressCard extends StatelessWidget {
  final double totalExpenses;
  final double budget;
  const _BudgetProgressCard(
      {required this.totalExpenses, required this.budget});

  @override
  Widget build(BuildContext context) {
    final ratio = (totalExpenses / budget).clamp(0.0, 1.0);
    final pct = (ratio * 100).toStringAsFixed(1);
    final overBudget = totalExpenses > budget;

    String _fmt(double n) {
      if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
      if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k DH';
      return '${n.toStringAsFixed(0)} DH';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: overBudget
            ? Border.all(color: const Color(0xFFFF4D4F).withAlpha(80))
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_rounded,
                  color: overBudget
                      ? const Color(0xFFFF4D4F)
                      : const Color(0xFF52C41A),
                  size: 18),
              const SizedBox(width: 8),
              Text('Budget',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: overBudget
                          ? const Color(0xFFFF4D4F)
                          : const Color(0xFF8A9BB0))),
              const Spacer(),
              Text('$pct%',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: overBudget
                          ? const Color(0xFFFF4D4F)
                          : const Color(0xFF52C41A))),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFFF0F4F8),
              color: overBudget
                  ? const Color(0xFFFF4D4F)
                  : const Color(0xFF52C41A),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Dépensé: ${_fmt(totalExpenses)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF5A6A7E))),
              Text('Budget: ${_fmt(budget)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF5A6A7E))),
            ],
          ),
          if (overBudget) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      size: 14, color: Color(0xFFFF4D4F)),
                  const SizedBox(width: 6),
                  Text(
                      'Dépassement: ${_fmt(totalExpenses - budget)}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFFF4D4F),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Shared sub-widgets
// ──────────────────────────────────────────────────────────
class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bg;
  const _MetricCard(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color,
      required this.bg});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const _SectionTitle(
      {required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color)),
        ],
      );
}

class _DocumentRow extends StatelessWidget {
  final String number;
  final String subtitle;
  final String amount;
  final String status;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _DocumentRow({
    required this.number,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  Color _statusColor(String s) => switch (s) {
        'PAID' || 'ACCEPTED' => const Color(0xFF52C41A),
        'OVERDUE' || 'REJECTED' => const Color(0xFFFF4D4F),
        'SENT' || 'PARTIALLY_PAID' => const Color(0xFF1677FF),
        'DRAFT' => const Color(0xFF8A9BB0),
        _ => const Color(0xFFFA8C16),
      };

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 6,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(number,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFF0A1628))),
                    if (subtitle.isNotEmpty)
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF8A9BB0))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(amount,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF0A1628))),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: _statusColor(status).withAlpha(20),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(status,
                        style: TextStyle(
                            fontSize: 10,
                            color: _statusColor(status),
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  color: color.withAlpha(120), size: 18),
            ],
          ),
        ),
      );
}

class _EmptySection extends StatelessWidget {
  final String label;
  const _EmptySection({required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(label,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF8A9BB0))),
        ),
      );
}
