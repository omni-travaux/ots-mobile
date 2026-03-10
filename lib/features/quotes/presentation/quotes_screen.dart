import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/quote_repository.dart';
import '../../../core/models/quote.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../core/auth/roles_service.dart';

class QuotesScreen extends ConsumerStatefulWidget {
  const QuotesScreen({super.key});

  @override
  ConsumerState<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends ConsumerState<QuotesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final quotesAsync = ref.watch(quotesProvider);
    final isManagerAsync = ref.watch(isManagerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      drawer: const AppDrawer(),
      floatingActionButton: isManagerAsync.value == true
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/quotes/new'),
              backgroundColor: const Color(0xFF722ED1),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Nouveau devis',
                  style: TextStyle(fontWeight: FontWeight.w600)),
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
            title: const Text('Devis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un devis...',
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
        body: quotesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(quotesProvider),
          ),
          data: (list) {
            final filtered = _search.isEmpty
                ? list
                : list.where((q) =>
                    q.number.toLowerCase().contains(_search) ||
                    q.subject.toLowerCase().contains(_search) ||
                    q.clientName.toLowerCase().contains(_search)).toList();

            return RefreshIndicator(
              onRefresh: () => ref.refresh(quotesProvider.future),
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4FF),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(Icons.description_outlined, size: 40, color: Color(0xFF1677FF)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _search.isEmpty ? 'Aucun devis' : 'Aucun résultat',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0A1628)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) => _QuoteCard(quote: filtered[i]),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  final Quote quote;
  const _QuoteCard({required this.quote});

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k DH';
    return '${n.toStringAsFixed(0)} DH';
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push('/quotes/${quote.id}'),
        child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.description_rounded, color: Color(0xFF722ED1), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quote.number,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF0A1628))),
                      const SizedBox(height: 2),
                      Text(quote.clientName,
                          style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 13)),
                    ],
                  ),
                ),
                Text(_fmt(quote.totalTtc),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0A1628))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(quote.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF5A6A7E), fontSize: 13)),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: quote.status),
              ],
            ),
          ],
        ),
      ));
}
