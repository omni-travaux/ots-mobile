import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/services/pdf_share_service.dart';
import '../data/invoice_repository.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/auth/roles_service.dart';
import '../../../core/models/invoice_detail.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/error_retry.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  final int invoiceId;
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(invoiceId));

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: invoiceAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Scaffold(
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
          body: ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(invoiceDetailProvider(invoiceId)),
          ),
        ),
        data: (invoice) => _InvoiceDetailView(invoice: invoice, invoiceId: invoiceId),
      ),
    );
  }
}

class _InvoiceDetailView extends ConsumerStatefulWidget {
  final InvoiceDetail invoice;
  final int invoiceId;
  const _InvoiceDetailView({required this.invoice, required this.invoiceId});

  @override
  ConsumerState<_InvoiceDetailView> createState() => _InvoiceDetailViewState();
}

class _InvoiceDetailViewState extends ConsumerState<_InvoiceDetailView> {
  bool _pdfLoading = false;
  bool _shareLoading = false;
  bool _actionLoading = false;

  Future<String?> _getPdfUrl() async {
    final api = ref.read(apiClientProvider);
    final response = await api.post('/invoices/${widget.invoiceId}/pdf');
    final data = response.data as Map<String, dynamic>;
    return data['url'] as String? ?? data['pdfUrl'] as String?;
  }

  Future<void> _downloadPdf() async {
    setState(() => _pdfLoading = true);
    try {
      final url = await _getPdfUrl();
      if (url != null) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        _showError('URL du PDF introuvable');
      }
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _shareLoading = true);
    try {
      final url = await _getPdfUrl();
      if (url == null) { _showError('URL du PDF introuvable'); return; }
      final number = widget.invoice.number.replaceAll('/', '-');
      if (!mounted) return;
      await PdfShareService.shareFromUrl(
        context,
        pdfUrl: url,
        fileName: 'Facture-$number.pdf',
      );
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) setState(() => _shareLoading = false);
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

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFF52C41A),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  List<String> _nextStatuses(String current) => switch (current) {
        'DRAFT' => ['SENT'],
        'SENT' => ['CANCELLED'],
        _ => [],
      };

  String _statusLabel(String s) => switch (s) {
        'DRAFT' => 'Brouillon',
        'SENT' => 'Envoyée',
        'PAID' => 'Payée',
        'OVERDUE' => 'En retard',
        'PARTIALLY_PAID' => 'Partiel',
        'CANCELLED' => 'Annulée',
        _ => s,
      };

  Future<void> _changeStatus(String newStatus) async {
    setState(() => _actionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.patch('/invoices/${widget.invoiceId}/status', data: {'status': newStatus});
      ref.invalidate(invoiceDetailProvider(widget.invoiceId));
      ref.invalidate(invoicesProvider);
      _showSuccess('Statut mis à jour : ${_statusLabel(newStatus)}');
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  void _showStatusSheet() {
    final nexts = _nextStatuses(widget.invoice.status);
    if (nexts.isEmpty) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _StatusSheet(
        currentStatus: widget.invoice.status,
        nextStatuses: nexts,
        statusLabel: _statusLabel,
        onSelect: (s) {
          Navigator.of(ctx).pop();
          _changeStatus(s);
        },
      ),
    );
  }

  void _showPaymentSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PaymentSheet(
        invoiceId: widget.invoiceId,
        remainingAmount: widget.invoice.remainingAmount,
        onSuccess: () {
          ref.invalidate(invoiceDetailProvider(widget.invoiceId));
          ref.invalidate(invoicesProvider);
          _showSuccess('Paiement enregistré');
        },
      ),
    );
  }

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(2)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(2)}k DH';
    return '${n.toStringAsFixed(2)} DH';
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final isPaid = inv.status == 'PAID';
    final isOverdue = inv.status == 'OVERDUE';
    final isCancelled = inv.status == 'CANCELLED';
    final lines = inv.lines.where((l) => l.lineType != 'SUBTOTAL').toList();
    final progressPct = inv.totals.totalTtc > 0
        ? (inv.paidAmount / inv.totals.totalTtc).clamp(0.0, 1.0)
        : 0.0;
    final canAct = !isPaid && !isCancelled;
    final nexts = _nextStatuses(inv.status);
    final isManagerAsync = ref.watch(isManagerProvider);
    final isManager = isManagerAsync.value ?? false;

    return CustomScrollView(
      slivers: [
        // Hero header
        SliverToBoxAdapter(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isCancelled
                    ? [const Color(0xFF3A3A3A), const Color(0xFF666666)]
                    : isOverdue
                        ? [const Color(0xFF7C0000), const Color(0xFFCF1322)]
                        : isPaid
                            ? [const Color(0xFF003D1A), const Color(0xFF52C41A)]
                            : [const Color(0xFF001A4D), const Color(0xFF0050C8)],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 20, right: 20, bottom: 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(25),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(inv.number,
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(inv.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13)),
                          const SizedBox(height: 8),
                          StatusBadge(status: inv.status),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10, runSpacing: 8,
                  children: [
                    _MetaChip(icon: Icons.person_rounded, label: inv.clientName),
                    _MetaChip(icon: Icons.calendar_today_rounded, label: 'Émise le ${inv.issueDate}'),
                    if (inv.dueDate != null)
                      _MetaChip(
                        icon: Icons.event_rounded,
                        label: 'Échéance ${inv.dueDate!}',
                        danger: isOverdue,
                      ),
                    if (inv.quoteNumber != null)
                      _MetaChip(icon: Icons.description_rounded, label: inv.quoteNumber!),
                    if (inv.projectName != null)
                      _MetaChip(icon: Icons.folder_rounded, label: inv.projectName!),
                  ],
                ),
              ],
            ),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Payment progress
                _PaymentCard(
                  paidAmount: inv.paidAmount,
                  remainingAmount: inv.remainingAmount,
                  totalTtc: inv.totals.totalTtc,
                  progress: progressPct,
                  isPaid: isPaid,
                  fmt: _fmt,
                ),

                // Manager actions
                if (isManager && canAct) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (!isPaid)
                        Expanded(
                          child: _ActionButton(
                            label: 'Enreg. paiement',
                            icon: Icons.payment_rounded,
                            color: const Color(0xFF52C41A),
                            filled: true,
                            loading: false,
                            onTap: _showPaymentSheet,
                          ),
                        ),
                      if (nexts.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionButton(
                            label: 'Changer statut',
                            icon: Icons.swap_horiz_rounded,
                            color: const Color(0xFF1677FF),
                            filled: false,
                            loading: _actionLoading,
                            onTap: _showStatusSheet,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                const SizedBox(height: 20),

                // Lines
                if (lines.isNotEmpty) ...[
                  const _SectionHeader('Lignes de facture'),
                  const SizedBox(height: 10),
                  _LinesCard(lines: lines, fmt: _fmt),
                  const SizedBox(height: 20),
                ],

                // Totals
                const _SectionHeader('Récapitulatif'),
                const SizedBox(height: 10),
                _TotalsCard(
                  ht: inv.totals.totalHt,
                  tax: inv.totals.taxTotal,
                  ttc: inv.totals.totalTtc,
                  fmt: _fmt,
                ),

                // Payments history
                if (inv.payments.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const _SectionHeader('Paiements reçus'),
                  const SizedBox(height: 10),
                  _PaymentsCard(payments: inv.payments, fmt: _fmt),
                ],

                const SizedBox(height: 24),

                // PDF buttons
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _pdfLoading ? null : _downloadPdf,
                          icon: _pdfLoading
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                          label: Text(_pdfLoading ? '...' : 'Télécharger',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF13C2C2),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _shareLoading ? null : _sharePdf,
                          icon: _shareLoading
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.share_rounded, size: 18),
                          label: Text(_shareLoading ? '...' : 'Partager',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF722ED1),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Action button ────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final bool loading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: filled ? Colors.white : color,
            ),
          )
        else
          Icon(icon, size: 18, color: filled ? Colors.white : color),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600,
          color: filled ? Colors.white : color,
        )),
      ],
    );

    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: filled ? null : Border.all(color: color, width: 1.5),
        ),
        child: Center(child: child),
      ),
    );
  }
}

// ─── Status bottom sheet ──────────────────────────────────────────

class _StatusSheet extends StatelessWidget {
  final String currentStatus;
  final List<String> nextStatuses;
  final String Function(String) statusLabel;
  final void Function(String) onSelect;

  const _StatusSheet({
    required this.currentStatus,
    required this.nextStatuses,
    required this.statusLabel,
    required this.onSelect,
  });

  Color _statusColor(String s) => switch (s) {
        'SENT' => const Color(0xFF1677FF),
        'CANCELLED' => const Color(0xFF8A9BB0),
        _ => const Color(0xFF1677FF),
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD0D9E3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Changer le statut',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0A1628))),
            const SizedBox(height: 6),
            Text('Statut actuel : ${statusLabel(currentStatus)}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF8A9BB0))),
            const SizedBox(height: 16),
            ...nextStatuses.map((s) {
              final color = _statusColor(s);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () => onSelect(s),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: color.withAlpha(15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withAlpha(60)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.arrow_forward_rounded, color: color, size: 18),
                        const SizedBox(width: 10),
                        Text(statusLabel(s),
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      );
}

// ─── Payment bottom sheet ─────────────────────────────────────────

class _PaymentSheet extends ConsumerStatefulWidget {
  final int invoiceId;
  final double remainingAmount;
  final VoidCallback onSuccess;

  const _PaymentSheet({
    required this.invoiceId,
    required this.remainingAmount,
    required this.onSuccess,
  });

  @override
  ConsumerState<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<_PaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  String _method = 'BANK_TRANSFER';
  DateTime _date = DateTime.now();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = widget.remainingAmount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  String _methodLabel(String m) => switch (m) {
        'CASH' => 'Espèces',
        'CHECK' => 'Chèque',
        'BANK_TRANSFER' => 'Virement bancaire',
        'CREDIT_CARD' => 'Carte bancaire',
        'OTHER' => 'Autre',
        _ => m,
      };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final api = ref.read(apiClientProvider);
      final paymentData = {
        'amount': double.parse(_amountCtrl.text.replaceAll(',', '.')),
        'paymentDate': _date.toIso8601String().substring(0, 10),
        'paymentMethod': _method,
        'reference': _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      };
      final formData = FormData.fromMap({
        'payment': MultipartFile.fromString(
          _jsonEncode(paymentData),
          contentType: DioMediaType('application', 'json'),
        ),
      });
      await api.postMultipart('/invoices/${widget.invoiceId}/payments', formData);
      if (mounted) {
        Navigator.of(context).pop();
        widget.onSuccess();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: const Color(0xFFFF4D4F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _jsonEncode(Map<String, dynamic> m) {
    final entries = m.entries.map((e) {
      final v = e.value;
      if (v == null) return '"${e.key}":null';
      if (v is String) return '"${e.key}":"$v"';
      return '"${e.key}":$v';
    }).join(',');
    return '{$entries}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD0D9E3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Enregistrer un paiement',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0A1628))),
            const SizedBox(height: 20),

            // Amount
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Montant (DH)',
                prefixIcon: Icon(Icons.payments_rounded, color: Color(0xFF1677FF)),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Requis';
                final n = double.tryParse(v.replaceAll(',', '.'));
                if (n == null || n <= 0) return 'Montant invalide';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Date
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, color: Color(0xFF1677FF), size: 20),
                    const SizedBox(width: 12),
                    Text(
                      '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
                      style: const TextStyle(fontSize: 15, color: Color(0xFF0A1628)),
                    ),
                    const Spacer(),
                    const Icon(Icons.arrow_drop_down, color: Color(0xFF8A9BB0)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Method
            DropdownButtonFormField<String>(
              value: _method,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Mode de paiement',
                prefixIcon: Icon(Icons.credit_card_rounded, color: Color(0xFF1677FF)),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
              items: ['CASH', 'CHECK', 'BANK_TRANSFER', 'CREDIT_CARD', 'OTHER']
                  .map((m) => DropdownMenuItem(value: m, child: Text(_methodLabel(m))))
                  .toList(),
              onChanged: (v) => setState(() => _method = v!),
            ),
            const SizedBox(height: 14),

            // Reference
            TextFormField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'Référence (optionnel)',
                prefixIcon: Icon(Icons.tag_rounded, color: Color(0xFF1677FF)),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF52C41A),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Enregistrer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared sub-widgets ───────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool danger;
  const _MetaChip({required this.icon, required this.label, this.danger = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: danger ? Colors.red.withAlpha(60) : Colors.white.withAlpha(25),
          borderRadius: BorderRadius.circular(20),
          border: danger ? Border.all(color: Colors.red.withAlpha(80)) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white.withAlpha(200)),
            const SizedBox(width: 5),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.white.withAlpha(200))),
            ),
          ],
        ),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0A1628)),
      );
}

class _PaymentCard extends StatelessWidget {
  final double paidAmount;
  final double remainingAmount;
  final double totalTtc;
  final double progress;
  final bool isPaid;
  final String Function(double) fmt;

  const _PaymentCard({
    required this.paidAmount,
    required this.remainingAmount,
    required this.totalTtc,
    required this.progress,
    required this.isPaid,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF13C2C2), size: 18),
                const SizedBox(width: 8),
                const Text('Paiement', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0A1628))),
                const Spacer(),
                if (isPaid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6FFED),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Soldée', style: TextStyle(color: Color(0xFF52C41A), fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFF0F4F8),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isPaid ? const Color(0xFF52C41A) : const Color(0xFF13C2C2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _PaymentStat(
                  label: 'Payé',
                  value: fmt(paidAmount),
                  color: const Color(0xFF52C41A),
                )),
                Expanded(child: _PaymentStat(
                  label: 'Restant',
                  value: fmt(remainingAmount),
                  color: remainingAmount > 0 ? const Color(0xFFFA8C16) : const Color(0xFF8A9BB0),
                )),
                Expanded(child: _PaymentStat(
                  label: 'Total',
                  value: fmt(totalTtc),
                  color: const Color(0xFF0A1628),
                )),
              ],
            ),
          ],
        ),
      );
}

class _PaymentStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PaymentStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
        ],
      );
}

class _LinesCard extends StatelessWidget {
  final List<InvoiceLineDetail> lines;
  final String Function(double) fmt;
  const _LinesCard({required this.lines, required this.fmt});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFF5F8FF),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
              ),
              child: const Row(
                children: [
                  Expanded(flex: 3, child: Text('Désignation', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8A9BB0)))),
                  Expanded(flex: 2, child: Text('Qté / PU', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8A9BB0)))),
                  Expanded(flex: 2, child: Text('Total', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8A9BB0)))),
                ],
              ),
            ),
            ...lines.asMap().entries.map((entry) {
              final i = entry.key;
              final line = entry.value;
              final isSection = line.lineType == 'SECTION';
              final isLast = i == lines.length - 1;
              return Container(
                decoration: BoxDecoration(
                  color: isSection ? const Color(0xFFF0F4F8) : Colors.white,
                  borderRadius: isLast
                      ? const BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16))
                      : null,
                  border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF0F4F8))),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: isSection
                    ? Row(children: [
                        const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF13C2C2)),
                        const SizedBox(width: 6),
                        Expanded(child: Text(line.designation ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF13C2C2)))),
                      ])
                    : Row(
                        children: [
                          Expanded(flex: 3, child: Text(line.designation ?? '',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF0A1628)))),
                          Expanded(
                            flex: 2,
                            child: Column(
                              children: [
                                if (line.quantity != null)
                                  Text('${_fmtQty(line.quantity!)} ${line.unitLabel ?? ''}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF5A6A7E))),
                                if (line.unitPrice != null)
                                  Text(fmt(line.unitPrice!),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF8A9BB0))),
                              ],
                            ),
                          ),
                          Expanded(flex: 2, child: Text(fmt(line.lineTotal),
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0A1628)))),
                        ],
                      ),
              );
            }),
          ],
        ),
      );

  String _fmtQty(double q) => q == q.truncate() ? q.toInt().toString() : q.toStringAsFixed(2);
}

class _TotalsCard extends StatelessWidget {
  final double ht;
  final double tax;
  final double ttc;
  final String Function(double) fmt;
  const _TotalsCard({required this.ht, required this.tax, required this.ttc, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final vatPct = ht > 0 ? (tax / ht * 100).round() : 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          _TotalRow(label: 'Total HT', value: fmt(ht)),
          const SizedBox(height: 8),
          _TotalRow(label: 'TVA ($vatPct%)', value: fmt(tax)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Color(0xFFF0F4F8)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total TTC', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0A1628))),
              Text(fmt(ttc), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF13C2C2))),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  const _TotalRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 14)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0A1628))),
        ],
      );
}

class _PaymentsCard extends StatelessWidget {
  final List<InvoicePaymentDetail> payments;
  final String Function(double) fmt;
  const _PaymentsCard({required this.payments, required this.fmt});

  String _methodLabel(String method) => switch (method) {
        'CASH' => 'Espèces',
        'CHECK' => 'Chèque',
        'BANK_TRANSFER' => 'Virement',
        'CREDIT_CARD' => 'Carte',
        _ => method,
      };

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: payments.asMap().entries.map((entry) {
            final i = entry.key;
            final p = entry.value;
            final isLast = i == payments.length - 1;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF0F4F8))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6FFED),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF52C41A), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_methodLabel(p.paymentMethod),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF0A1628))),
                        Text(p.paymentDate,
                            style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 12)),
                        if (p.reference != null)
                          Text('Réf: ${p.reference}',
                              style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 11)),
                      ],
                    ),
                  ),
                  Text(fmt(p.amount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF52C41A))),
                ],
              ),
            );
          }).toList(),
        ),
      );
}
