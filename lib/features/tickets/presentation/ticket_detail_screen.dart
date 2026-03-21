import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/ticket_repository.dart';
import '../../../core/models/ticket.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/auth/roles_service.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/status_badge.dart';

const _priorityColor = {
  'LOW': Color(0xFF52C41A),
  'MEDIUM': Color(0xFF1677FF),
  'HIGH': Color(0xFFFA8C16),
  'CRITICAL': Color(0xFFFF4D4F),
};

const _priorityLabel = {
  'LOW': 'Faible',
  'MEDIUM': 'Moyen',
  'HIGH': 'Élevé',
  'CRITICAL': 'Critique',
};

const _typeLabel = {
  'BUG': 'Bug',
  'REMARK': 'Remarque',
  'FEATURE_REQUEST': 'Demande',
  'QUESTION': 'Question',
};

const _statusOptions = ['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED'];

const _statusLabel = {
  'OPEN': 'Ouvert',
  'IN_PROGRESS': 'En cours',
  'RESOLVED': 'Résolu',
  'CLOSED': 'Fermé',
};

class TicketDetailScreen extends ConsumerWidget {
  final int ticketId;
  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketAsync = ref.watch(ticketDetailProvider(ticketId));

    return ticketAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF0F4F8),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(ticketDetailProvider(ticketId)),
        ),
      ),
      data: (ticket) => _TicketDetailView(ticket: ticket, ticketId: ticketId),
    );
  }
}

class _TicketDetailView extends ConsumerStatefulWidget {
  final TicketDetail ticket;
  final int ticketId;
  const _TicketDetailView({required this.ticket, required this.ticketId});

  @override
  ConsumerState<_TicketDetailView> createState() => _TicketDetailViewState();
}

class _TicketDetailViewState extends ConsumerState<_TicketDetailView> {
  final _commentController = TextEditingController();
  bool _submitting = false;
  bool _statusLoading = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final api = ref.read(apiClientProvider);
      await addComment(api, widget.ticketId, text);
      _commentController.clear();
      ref.invalidate(ticketDetailProvider(widget.ticketId));
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    setState(() => _statusLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      await updateTicket(
        api,
        ticketId: widget.ticketId,
        title: widget.ticket.title,
        description: widget.ticket.description,
        type: widget.ticket.type,
        priority: widget.ticket.priority,
        status: newStatus,
        assignedTo: widget.ticket.assignedTo,
        projectId: widget.ticket.projectId,
      );
      ref.invalidate(ticketDetailProvider(widget.ticketId));
      ref.invalidate(ticketsProvider);
      ref.invalidate(myTicketsProvider);
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) setState(() => _statusLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFFFF4D4F),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final isManagerAsync = ref.watch(isManagerProvider);
    final isManager = isManagerAsync.value ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0A1628),
        elevation: 0,
        title: Text(
          '#${t.id} — ${t.title}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (isManager && !_statusLoading)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: _changeStatus,
              itemBuilder: (_) => _statusOptions
                  .where((s) => s != t.status)
                  .map((s) => PopupMenuItem(
                        value: s,
                        child: Text(_statusLabel[s] ?? s),
                      ))
                  .toList(),
            ),
          if (_statusLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status + priority + type badges
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge(status: t.status),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (_priorityColor[t.priority] ?? Colors.grey).withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (_priorityColor[t.priority] ?? Colors.grey).withAlpha(100),
                          ),
                        ),
                        child: Text(
                          _priorityLabel[t.priority] ?? t.priority,
                          style: TextStyle(
                            color: _priorityColor[t.priority] ?? Colors.grey,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4F8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _typeLabel[t.type] ?? t.type,
                          style: const TextStyle(
                            color: Color(0xFF5A6A7E),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Description card
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Description',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Color(0xFF5A6A7E))),
                        const SizedBox(height: 8),
                        Text(t.description,
                            style: const TextStyle(
                                fontSize: 14, color: Color(0xFF0A1628), height: 1.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Meta card
                  _SectionCard(
                    child: Column(
                      children: [
                        _MetaRow(icon: Icons.person_outline, label: 'Soumis par', value: t.createdBy),
                        if (t.assignedTo != null)
                          _MetaRow(
                              icon: Icons.assignment_ind_outlined,
                              label: 'Assigné à',
                              value: t.assignedTo!),
                        if (t.projectName != null)
                          _MetaRow(
                              icon: Icons.folder_outlined,
                              label: 'Projet',
                              value: t.projectName!),
                        _MetaRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Créé le',
                            value: _formatDate(t.createdAt)),
                        if (t.resolvedAt != null)
                          _MetaRow(
                              icon: Icons.check_circle_outline,
                              label: 'Résolu le',
                              value: _formatDate(t.resolvedAt!)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Comments
                  if (t.comments.isNotEmpty) ...[
                    const Text('Commentaires',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Color(0xFF0A1628))),
                    const SizedBox(height: 8),
                    ...t.comments.map((c) => _CommentBubble(comment: c)),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ),

          // Comment input
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withAlpha(15),
                    blurRadius: 8,
                    offset: const Offset(0, -2))
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Ajouter un commentaire…',
                      hintStyle: const TextStyle(color: Color(0xFF8A9BB0)),
                      filled: true,
                      fillColor: const Color(0xFFF0F4F8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.newline,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _submitting ? null : _submitComment,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _submitting
                          ? const Color(0xFFD9E6F2)
                          : const Color(0xFF1677FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _submitting
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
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
        child: child,
      );
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _MetaRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFF8A9BB0)),
            const SizedBox(width: 8),
            Text(label,
                style:
                    const TextStyle(fontSize: 12, color: Color(0xFF8A9BB0))),
            const Spacer(),
            Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0A1628))),
          ],
        ),
      );
}

class _CommentBubble extends StatelessWidget {
  final TicketComment comment;
  const _CommentBubble({required this.comment});

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(8),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: const Color(0xFFE6F4FF),
                  child: Text(
                    comment.createdBy.isNotEmpty
                        ? comment.createdBy[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: Color(0xFF1677FF),
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Text(comment.createdBy,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Color(0xFF0A1628))),
                const Spacer(),
                Text(_formatDate(comment.createdAt),
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF8A9BB0))),
              ],
            ),
            const SizedBox(height: 8),
            Text(comment.content,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF0A1628), height: 1.4)),
          ],
        ),
      );
}
