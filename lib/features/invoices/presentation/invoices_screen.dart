import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/invoice_repository.dart';
import '../../../core/models/invoice.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/app_drawer.dart';

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      drawer: const AppDrawer(),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF0A1628),
            elevation: 0,
            title: const Text('Factures', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Rechercher une facture...',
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
        body: invoicesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(invoicesProvider),
          ),
          data: (list) {
            final filtered = _search.isEmpty
                ? list
                : list.where((inv) =>
                    inv.number.toLowerCase().contains(_search) ||
                    inv.clientName.toLowerCase().contains(_search)).toList();

            return RefreshIndicator(
              onRefresh: () => ref.refresh(invoicesProvider.future),
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6FFFB),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(Icons.receipt_long_outlined, size: 40, color: Color(0xFF13C2C2)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _search.isEmpty ? 'Aucune facture' : 'Aucun résultat',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0A1628)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) => _InvoiceCard(invoice: filtered[i]),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final Invoice invoice;
  const _InvoiceCard({required this.invoice});

  bool get _isOverdue => invoice.status == 'OVERDUE';

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k DH';
    return '${n.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push('/invoices/${invoice.id}'),
        child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: _isOverdue ? Border.all(color: const Color(0xFFFF4D4F).withAlpha(80)) : null,
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            if (_isOverdue)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F0),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFFF4D4F)),
                    SizedBox(width: 6),
                    Text('Paiement en retard', style: TextStyle(fontSize: 12, color: Color(0xFFFF4D4F), fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: _isOverdue ? const Color(0xFFFFF1F0) : const Color(0xFFE6FFFB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.receipt_long_rounded,
                            color: _isOverdue ? const Color(0xFFFF4D4F) : const Color(0xFF13C2C2), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(invoice.number,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF0A1628))),
                            const SizedBox(height: 2),
                            Text(invoice.clientName,
                                style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 13)),
                          ],
                        ),
                      ),
                      Text(_fmt(invoice.totalTtc),
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _isOverdue ? const Color(0xFFFF4D4F) : const Color(0xFF0A1628))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 13, color: Color(0xFF8A9BB0)),
                      const SizedBox(width: 4),
                      Text(invoice.issueDate,
                          style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 12)),
                      if (invoice.dueDate != null) ...[
                        const SizedBox(width: 12),
                        const Icon(Icons.event_outlined, size: 13, color: Color(0xFF8A9BB0)),
                        const SizedBox(width: 4),
                        Text(invoice.dueDate!,
                            style: TextStyle(
                                color: _isOverdue ? const Color(0xFFFF4D4F) : const Color(0xFF8A9BB0),
                                fontSize: 12,
                                fontWeight: _isOverdue ? FontWeight.w600 : FontWeight.normal)),
                      ],
                      const Spacer(),
                      StatusBadge(status: invoice.status),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ));
}
