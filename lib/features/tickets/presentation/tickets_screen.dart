import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/ticket_repository.dart';
import '../../../core/models/ticket.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/app_drawer.dart';

const _priorityColor = {
  'LOW': Color(0xFF52C41A),
  'MEDIUM': Color(0xFF1677FF),
  'HIGH': Color(0xFFFA8C16),
  'CRITICAL': Color(0xFFFF4D4F),
};

const _typeIcon = {
  'BUG': Icons.bug_report_rounded,
  'REMARK': Icons.chat_bubble_outline_rounded,
  'FEATURE_REQUEST': Icons.lightbulb_outline_rounded,
  'QUESTION': Icons.help_outline_rounded,
};

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key});

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  String _search = '';
  String? _filterStatus;
  bool _mineOnly = false;

  static const _statuses = ['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED'];

  @override
  Widget build(BuildContext context) {
    final provider = _mineOnly ? myTicketsProvider : ticketsProvider;
    final ticketsAsync = ref.watch(provider);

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
            title: const Text('Support', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            actions: [
              IconButton(
                icon: Icon(
                  _mineOnly ? Icons.person : Icons.person_outline,
                  color: _mineOnly ? const Color(0xFF1677FF) : const Color(0xFF5A6A7E),
                ),
                tooltip: 'Mes tickets',
                onPressed: () => setState(() => _mineOnly = !_mineOnly),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(108),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v.toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Rechercher un ticket…',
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
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _FilterChip(
                          label: 'Tous',
                          selected: _filterStatus == null,
                          onTap: () => setState(() => _filterStatus = null),
                        ),
                        const SizedBox(width: 8),
                        ..._statuses.map((s) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _FilterChip(
                                label: _statusLabel(s),
                                selected: _filterStatus == s,
                                onTap: () => setState(
                                    () => _filterStatus = _filterStatus == s ? null : s),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
        body: ticketsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(provider),
          ),
          data: (list) {
            final filtered = list.where((t) {
              final matchSearch = _search.isEmpty ||
                  t.title.toLowerCase().contains(_search) ||
                  t.createdBy.toLowerCase().contains(_search);
              final matchStatus = _filterStatus == null || t.status == _filterStatus;
              return matchSearch && matchStatus;
            }).toList();

            return RefreshIndicator(
              onRefresh: () => ref.refresh(provider.future),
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
                            child: const Icon(Icons.support_agent_rounded,
                                size: 40, color: Color(0xFF1677FF)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _search.isEmpty && _filterStatus == null
                                ? 'Aucun ticket'
                                : 'Aucun résultat',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0A1628)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) => _TicketCard(ticket: filtered[i]),
                    ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tickets/new'),
        backgroundColor: const Color(0xFF1677FF),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nouveau ticket',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  String _statusLabel(String s) => switch (s) {
        'OPEN' => 'Ouvert',
        'IN_PROGRESS' => 'En cours',
        'RESOLVED' => 'Résolu',
        'CLOSED' => 'Fermé',
        _ => s,
      };
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1677FF) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? const Color(0xFF1677FF) : const Color(0xFFD9E6F2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : const Color(0xFF5A6A7E),
            ),
          ),
        ),
      );
}

class _TicketCard extends StatelessWidget {
  final TicketSummary ticket;
  const _TicketCard({required this.ticket});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push('/tickets/${ticket.id}'),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(
                color: _priorityColor[ticket.priority] ?? Colors.grey,
                width: 3,
              ),
            ),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _typeIcon[ticket.type] ?? Icons.confirmation_number_rounded,
                      size: 16,
                      color: const Color(0xFF8A9BB0),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ticket.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF0A1628),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: ticket.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  ticket.description,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF8A9BB0)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (ticket.projectName != null) ...[
                      const Icon(Icons.folder_outlined, size: 12, color: Color(0xFF8A9BB0)),
                      const SizedBox(width: 4),
                      Text(ticket.projectName!,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
                      const SizedBox(width: 10),
                    ],
                    const Icon(Icons.person_outline, size: 12, color: Color(0xFF8A9BB0)),
                    const SizedBox(width: 4),
                    Text(ticket.createdBy,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
                    const Spacer(),
                    if (ticket.commentCount > 0) ...[
                      const Icon(Icons.chat_bubble_outline, size: 12, color: Color(0xFF8A9BB0)),
                      const SizedBox(width: 4),
                      Text('${ticket.commentCount}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
