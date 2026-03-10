import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/quote_repository.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/quote_detail.dart';
import '../../../core/auth/roles_service.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/services/pdf_share_service.dart';
import '../../../shared/widgets/error_retry.dart';

class QuoteDetailScreen extends ConsumerWidget {
  final int quoteId;
  const QuoteDetailScreen({super.key, required this.quoteId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quoteAsync = ref.watch(quoteDetailProvider(quoteId));

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: quoteAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Scaffold(
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
          body: ErrorRetry(
            error: e,
            onRetry: () => ref.invalidate(quoteDetailProvider(quoteId)),
          ),
        ),
        data: (quote) => _QuoteDetailView(quote: quote, quoteId: quoteId),
      ),
    );
  }
}

class _QuoteDetailView extends ConsumerStatefulWidget {
  final QuoteDetail quote;
  final int quoteId;
  const _QuoteDetailView({required this.quote, required this.quoteId});

  @override
  ConsumerState<_QuoteDetailView> createState() => _QuoteDetailViewState();
}

class _QuoteDetailViewState extends ConsumerState<_QuoteDetailView> {
  bool _pdfLoading = false;
  bool _shareLoading = false;
  bool _actionLoading = false;

  // ── helpers ──────────────────────────────────────────────

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(2)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(2)}k DH';
    return '${n.toStringAsFixed(2)} DH';
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(msg)),
      ]),
      backgroundColor: error ? const Color(0xFFFF4D4F) : const Color(0xFF52C41A),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── PDF ──────────────────────────────────────────────────

  Future<String?> _getPdfUrl() async {
    final api = ref.read(apiClientProvider);
    final response = await api.post('/quotes/${widget.quoteId}/pdf');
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
        _snack('URL du PDF introuvable', error: true);
      }
    } catch (e) {
      _snack('Erreur: $e', error: true);
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _shareLoading = true);
    try {
      final url = await _getPdfUrl();
      if (url == null) { _snack('URL du PDF introuvable', error: true); return; }
      final number = widget.quote.number.replaceAll('/', '-');
      if (!mounted) return;
      await PdfShareService.shareFromUrl(
        context,
        pdfUrl: url,
        fileName: 'Devis-$number.pdf',
      );
    } catch (e) {
      _snack('Erreur: $e', error: true);
    } finally {
      if (mounted) setState(() => _shareLoading = false);
    }
  }

  // ── Change status ─────────────────────────────────────────

  List<(String, String, Color, IconData)> _nextStatuses(String current) {
    return switch (current) {
      'DRAFT' => [('SENT', 'Envoyé', const Color(0xFF1677FF), Icons.send_rounded)],
      'SENT'  => [
          ('ACCEPTED', 'Accepté', const Color(0xFF52C41A), Icons.check_circle_rounded),
          ('REJECTED', 'Refusé',  const Color(0xFFFF4D4F), Icons.cancel_rounded),
        ],
      _ => [],
    };
  }

  Future<void> _changeStatus() async {
    final options = _nextStatuses(widget.quote.status);
    if (options.isEmpty) return;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _StatusSheet(
        title: 'Changer le statut',
        options: options,
        onSelect: (newStatus) async {
          Navigator.of(ctx).pop();
          setState(() => _actionLoading = true);
          try {
            final api = ref.read(apiClientProvider);
            await api.patch('/quotes/${widget.quoteId}/status',
                data: jsonEncode({'status': newStatus}));
            ref.invalidate(quoteDetailProvider(widget.quoteId));
            ref.invalidate(quotesProvider);
            _snack('Statut mis à jour');
          } catch (e) {
            _snack('Erreur: $e', error: true);
          } finally {
            if (mounted) setState(() => _actionLoading = false);
          }
        },
      ),
    );
  }

  // ── Convert to invoice ────────────────────────────────────

  Future<void> _convertToInvoice() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Convertir en facture',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: const Text('Créer une facture complète à partir de ce devis ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF52C41A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _actionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      final resp = await api.post('/quotes/${widget.quoteId}/convert-to-invoice',
          data: jsonEncode({'invoiceType': 'FULL'}));
      final data = resp.data as Map<String, dynamic>;
      final invoiceId = data['id'] as int?;
      ref.invalidate(quotesProvider);
      _snack('Facture créée avec succès');
      if (invoiceId != null && mounted) {
        context.push('/invoices/$invoiceId');
      }
    } catch (e) {
      _snack('Erreur: $e', error: true);
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  // ── Duplicate ─────────────────────────────────────────────

  Future<void> _duplicate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Dupliquer le devis',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: const Text('Une copie brouillon sera créée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFA8C16),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Dupliquer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _actionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      final resp = await api.post('/quotes/${widget.quoteId}/duplicate');
      final data = resp.data as Map<String, dynamic>;
      final newId = data['id'] as int?;
      ref.invalidate(quotesProvider);
      _snack('Devis dupliqué');
      if (newId != null && mounted) {
        context.push('/quotes/$newId');
      }
    } catch (e) {
      _snack('Erreur: $e', error: true);
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final isManagerAsync = ref.watch(isManagerProvider);
    final isManager = isManagerAsync.value == true;
    final lines = quote.lines.where((l) => l.lineType != 'SUBTOTAL').toList();
    final canChangeStatus = _nextStatuses(quote.status).isNotEmpty;
    final canConvert = quote.status == 'ACCEPTED';

    return CustomScrollView(
      slivers: [
        // ── Hero header ──────────────────────────────────────
        SliverToBoxAdapter(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3B0069), Color(0xFF722ED1)],
              ),
              borderRadius: BorderRadius.only(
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
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 18),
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
                      child: const Icon(Icons.description_rounded,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(quote.number,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(quote.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.white.withAlpha(180),
                                  fontSize: 13)),
                          const SizedBox(height: 8),
                          StatusBadge(status: quote.status),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10, runSpacing: 8,
                  children: [
                    _MetaChip(icon: Icons.person_rounded, label: quote.clientName),
                    _MetaChip(icon: Icons.calendar_today_rounded,
                        label: 'Valide jusqu\'au ${quote.validityDate}'),
                    if (quote.projectName != null)
                      _MetaChip(icon: Icons.folder_rounded, label: quote.projectName!),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── Content ──────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lines
                if (lines.isNotEmpty) ...[
                  const _SectionHeader('Lignes du devis'),
                  const SizedBox(height: 10),
                  _LinesCard(lines: lines, fmt: _fmt),
                  const SizedBox(height: 20),
                ],

                // Totals
                const _SectionHeader('Récapitulatif'),
                const SizedBox(height: 10),
                _TotalsCard(
                  ht: quote.totals.totalHt,
                  tax: quote.totals.taxTotal,
                  ttc: quote.totals.totalTtc,
                  fmt: _fmt,
                ),

                const SizedBox(height: 24),

                // ── PDF buttons ─────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.picture_as_pdf_rounded,
                        label: _pdfLoading ? 'Génération...' : 'Télécharger',
                        color: const Color(0xFF722ED1),
                        loading: _pdfLoading,
                        onTap: _downloadPdf,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.share_rounded,
                        label: _shareLoading ? 'Préparation...' : 'Partager',
                        color: const Color(0xFF13C2C2),
                        loading: _shareLoading,
                        onTap: _sharePdf,
                      ),
                    ),
                  ],
                ),

                // ── Manager actions ──────────────────────────
                if (isManager) ...[
                  const SizedBox(height: 10),

                  if (_actionLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else ...[
                    if (canChangeStatus) ...[
                      _ActionButton(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Changer le statut',
                        color: const Color(0xFF1677FF),
                        outlined: true,
                        onTap: _changeStatus,
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (canConvert) ...[
                      _ActionButton(
                        icon: Icons.receipt_long_rounded,
                        label: 'Convertir en facture',
                        color: const Color(0xFF52C41A),
                        onTap: _convertToInvoice,
                      ),
                      const SizedBox(height: 10),
                    ],

                    _ActionButton(
                      icon: Icons.copy_rounded,
                      label: 'Dupliquer ce devis',
                      color: const Color(0xFFFA8C16),
                      outlined: true,
                      onTap: _duplicate,
                    ),
                  ],
                ],

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Shared sub-widgets ────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool outlined;
  final bool loading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.outlined = false,
    this.loading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        loading
            ? SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: outlined ? color : Colors.white))
            : Icon(icon, size: 18),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );

    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton(
          onPressed: loading ? null : onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: child,
      ),
    );
  }
}

class _StatusSheet extends StatelessWidget {
  final String title;
  final List<(String, String, Color, IconData)> options;
  final void Function(String) onSelect;
  const _StatusSheet(
      {required this.title, required this.options, required this.onSelect});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withAlpha(80),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0A1628))),
            const SizedBox(height: 16),
            ...options.map((opt) {
              final (status, label, color, icon) = opt;
              return GestureDetector(
                onTap: () => onSelect(status),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color.withAlpha(15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withAlpha(60)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withAlpha(25),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Text(label,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: color)),
                      const Spacer(),
                      Icon(Icons.chevron_right_rounded,
                          color: color.withAlpha(120), size: 20),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      );
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(25),
          borderRadius: BorderRadius.circular(20),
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
                  style:
                      TextStyle(fontSize: 12, color: Colors.white.withAlpha(200))),
            ),
          ],
        ),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Text(title,
      style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0A1628)));
}

class _LinesCard extends StatelessWidget {
  final List<QuoteLineDetail> lines;
  final String Function(double) fmt;
  const _LinesCard({required this.lines, required this.fmt});

  String _fmtQty(double q) =>
      q == q.truncate() ? q.toInt().toString() : q.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) => Container(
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
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFF5F8FF),
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16)),
              ),
              child: const Row(
                children: [
                  Expanded(
                      flex: 3,
                      child: Text('Désignation',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A9BB0)))),
                  Expanded(
                      flex: 2,
                      child: Text('Qté / PU',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A9BB0)))),
                  Expanded(
                      flex: 2,
                      child: Text('Total',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A9BB0)))),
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
                      ? const BorderRadius.only(
                          bottomLeft: Radius.circular(16),
                          bottomRight: Radius.circular(16))
                      : null,
                  border: isLast
                      ? null
                      : const Border(
                          bottom: BorderSide(color: Color(0xFFF0F4F8))),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: isSection
                    ? Row(children: [
                        const Icon(Icons.chevron_right_rounded,
                            size: 16, color: Color(0xFF722ED1)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(line.designation ?? '',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Color(0xFF722ED1))),
                        ),
                      ])
                    : Row(
                        children: [
                          Expanded(
                              flex: 3,
                              child: Text(line.designation ?? '',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF0A1628)))),
                          Expanded(
                            flex: 2,
                            child: Column(children: [
                              if (line.quantity != null)
                                Text(
                                    '${_fmtQty(line.quantity!)} ${line.unitLabel ?? ''}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF5A6A7E))),
                              if (line.unitPrice != null)
                                Text(fmt(line.unitPrice!),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF8A9BB0))),
                            ]),
                          ),
                          Expanded(
                              flex: 2,
                              child: Text(fmt(line.lineTotal),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0A1628)))),
                        ],
                      ),
              );
            }),
          ],
        ),
      );
}

class _TotalsCard extends StatelessWidget {
  final double ht;
  final double tax;
  final double ttc;
  final String Function(double) fmt;
  const _TotalsCard(
      {required this.ht,
      required this.tax,
      required this.ttc,
      required this.fmt});

  @override
  Widget build(BuildContext context) {
    final vatPct = ht > 0 ? (tax / ht * 100).round() : 0;
    return Container(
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
        children: [
          _TRow(label: 'Total HT', value: fmt(ht)),
          const SizedBox(height: 8),
          _TRow(label: 'TVA ($vatPct%)', value: fmt(tax)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Color(0xFFF0F4F8)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total TTC',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628))),
              Text(fmt(ttc),
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF722ED1))),
            ],
          ),
        ],
      ),
    );
  }
}

class _TRow extends StatelessWidget {
  final String label;
  final String value;
  const _TRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 14)),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0A1628))),
        ],
      );
}
