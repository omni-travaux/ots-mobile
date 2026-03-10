import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/expense_repository.dart';
import '../../../core/models/expense.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../core/auth/roles_service.dart';

const _categoryMeta = {
  'MATERIAUX':     (label: 'Matériaux',     icon: Icons.inventory_2_rounded,    color: Color(0xFF1677FF), bg: Color(0xFFE6F4FF)),
  'MAIN_OEUVRE':   (label: 'Main d\'œuvre', icon: Icons.people_rounded,          color: Color(0xFF722ED1), bg: Color(0xFFF3EEFF)),
  'MATERIEL':      (label: 'Matériel',      icon: Icons.construction_rounded,    color: Color(0xFFFA8C16), bg: Color(0xFFFFF7E6)),
  'TRANSPORT':     (label: 'Transport',     icon: Icons.local_shipping_rounded,  color: Color(0xFF13C2C2), bg: Color(0xFFE6FFFB)),
  'SOUS_TRAITANCE':(label: 'Sous-trait.',   icon: Icons.handshake_rounded,       color: Color(0xFF52C41A), bg: Color(0xFFF6FFED)),
  'AUTRE':         (label: 'Autre',         icon: Icons.receipt_rounded,         color: Color(0xFF8A9BB0), bg: Color(0xFFF0F4F8)),
};

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expensesProvider);
    final isManagerAsync = ref.watch(isManagerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      drawer: const AppDrawer(),
      floatingActionButton: isManagerAsync.value == true
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/expenses/add'),
              backgroundColor: const Color(0xFFFA8C16),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label:
                  const Text('Dépense', style: TextStyle(fontWeight: FontWeight.w600)),
            )
          : null,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF0A1628),
            elevation: 0,
            title: const Text('Dépenses', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Rechercher une dépense...',
                    hintStyle: const TextStyle(color: Color(0xFF8A9BB0)),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF8A9BB0), size: 20),
                    filled: true,
                    fillColor: const Color(0xFFF0F4F8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
            ),
          ),
        ],
        body: expensesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(expensesProvider),
          ),
          data: (list) {
            final filtered = _search.isEmpty
                ? list
                : list.where((e) =>
                    e.description.toLowerCase().contains(_search) ||
                    e.category.toLowerCase().contains(_search)).toList();

            return RefreshIndicator(
              onRefresh: () => ref.refresh(expensesProvider.future),
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7E6),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(Icons.payments_outlined, size: 40, color: Color(0xFFFA8C16)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _search.isEmpty ? 'Aucune dépense' : 'Aucun résultat',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0A1628)),
                          ),
                          const SizedBox(height: 8),
                          if (_search.isEmpty)
                            const Text('Ajoutez votre première dépense',
                                style: TextStyle(color: Color(0xFF8A9BB0), fontSize: 13)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) => _ExpenseCard(expense: filtered[i]),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final Expense expense;
  const _ExpenseCard({required this.expense});

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k DH';
    return '${n.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context) {
    final meta = _categoryMeta[expense.category] ??
        (label: expense.category, icon: Icons.receipt_rounded, color: const Color(0xFF8A9BB0), bg: const Color(0xFFF0F4F8));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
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
                Text(expense.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF0A1628))),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: meta.bg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(meta.label,
                          style: TextStyle(fontSize: 11, color: meta.color, fontWeight: FontWeight.w500)),
                    ),
                    const SizedBox(width: 8),
                    Text(expense.date,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF8A9BB0))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(_fmt(expense.amount),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0A1628))),
        ],
      ),
    );
  }
}
