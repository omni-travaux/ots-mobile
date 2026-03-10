import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';
import '../data/quote_repository.dart';
import '../../projects/data/project_repository.dart';

// ──────────────────────────────────────────────────────────
// Client model
// ──────────────────────────────────────────────────────────
class _Client {
  final int id;
  final String name;
  _Client({required this.id, required this.name});
  factory _Client.fromJson(Map<String, dynamic> j) {
    final company = j['companyName'] as String?;
    final first = j['firstName'] as String? ?? '';
    final last = j['lastName'] as String? ?? '';
    final name = (company != null && company.isNotEmpty)
        ? company
        : '$first $last'.trim();
    return _Client(id: j['id'] as int, name: name.isEmpty ? '—' : name);
  }
}

final _clientsProvider = FutureProvider<List<_Client>>((ref) async {
  final api = ref.read(apiClientProvider);
  final resp = await api.get('/clients', params: {'size': '100'});
  final data = resp.data as Map<String, dynamic>;
  return ((data['content'] as List?) ?? [])
      .cast<Map<String, dynamic>>()
      .map(_Client.fromJson)
      .toList();
});

// ──────────────────────────────────────────────────────────
// Line item model
// ──────────────────────────────────────────────────────────
class _LineItem {
  String designation;
  double quantity;
  double unitPrice;
  String unitLabel;

  _LineItem({
    this.designation = '',
    this.quantity = 1.0,
    this.unitPrice = 0.0,
    this.unitLabel = 'u',
  });

  double get total => quantity * unitPrice;
}

// ──────────────────────────────────────────────────────────
// Screen
// ──────────────────────────────────────────────────────────
class CreateQuoteScreen extends ConsumerStatefulWidget {
  const CreateQuoteScreen({super.key});

  @override
  ConsumerState<CreateQuoteScreen> createState() => _CreateQuoteScreenState();
}

class _CreateQuoteScreenState extends ConsumerState<CreateQuoteScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _selectedClientId;
  int? _selectedProjectId;
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime _validityDate = DateTime.now().add(const Duration(days: 30));
  final List<_LineItem> _lines = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _fmt(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M DH';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k DH';
    return '${n.toStringAsFixed(2)} DH';
  }

  double get _totalHt =>
      _lines.fold(0.0, (sum, l) => sum + l.total);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _validityDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('fr', 'FR'),
    );
    if (picked != null) setState(() => _validityDate = picked);
  }

  void _addLine() {
    setState(() => _lines.add(_LineItem()));
  }

  void _removeLine(int index) {
    setState(() => _lines.removeAt(index));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un client')),
      );
      return;
    }
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez au moins une ligne')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final api = ref.read(apiClientProvider);
      final validityStr =
          '${_validityDate.year}-${_validityDate.month.toString().padLeft(2, '0')}-${_validityDate.day.toString().padLeft(2, '0')}';

      final body = {
        'clientId': _selectedClientId,
        if (_selectedProjectId != null) 'projectId': _selectedProjectId,
        'subject': _subjectCtrl.text.trim(),
        'validityDate': validityStr,
        if (_descCtrl.text.trim().isNotEmpty)
          'description': _descCtrl.text.trim(),
        'lines': _lines.asMap().entries.map((entry) {
          final i = entry.key;
          final l = entry.value;
          return {
            'lineType': 'PRODUCT',
            'lineOrder': i + 1,
            'product': {
              'designation': l.designation,
              'quantity': l.quantity,
              'unitPrice': l.unitPrice,
              'unitLabel': l.unitLabel,
            },
          };
        }).toList(),
      };

      await api.post('/quotes', data: body);

      // Invalidate quotes list so it refreshes
      ref.invalidate(quotesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Devis créé avec succès'),
            backgroundColor: Color(0xFF52C41A),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: const Color(0xFFFF4D4F),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(_clientsProvider);
    final projectsAsync = ref.watch(projectsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0A1628),
        elevation: 0,
        title: const Text('Nouveau devis',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Créer',
                    style: TextStyle(
                        color: Color(0xFF722ED1), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Client ──────────────────────────────────────
            _SectionCard(
              title: 'Informations',
              children: [
                // Client dropdown
                clientsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Erreur clients: $e',
                      style: const TextStyle(color: Color(0xFFFF4D4F))),
                  data: (clients) => DropdownButtonFormField<int>(
                    decoration: _inputDeco('Client *'),
                    value: _selectedClientId,
                    hint: const Text('Sélectionner un client'),
                    items: clients
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedClientId = v),
                    validator: (v) => v == null ? 'Client requis' : null,
                  ),
                ),
                const SizedBox(height: 14),

                // Project dropdown (optional)
                projectsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (projects) => DropdownButtonFormField<int?>(
                    decoration: _inputDeco('Projet (optionnel)'),
                    value: _selectedProjectId,
                    hint: const Text('Aucun projet'),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('Aucun projet')),
                      ...projects.map((p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(p.name,
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setState(() => _selectedProjectId = v),
                  ),
                ),
                const SizedBox(height: 14),

                // Subject
                TextFormField(
                  controller: _subjectCtrl,
                  decoration: _inputDeco('Objet *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Objet requis' : null,
                ),
                const SizedBox(height: 14),

                // Validity date
                GestureDetector(
                  onTap: _pickDate,
                  child: AbsorbPointer(
                    child: TextFormField(
                      decoration: _inputDeco('Date de validité *').copyWith(
                        suffixIcon: const Icon(Icons.calendar_today_outlined,
                            color: Color(0xFF8A9BB0), size: 18),
                      ),
                      controller: TextEditingController(
                        text:
                            '${_validityDate.day.toString().padLeft(2, '0')}/${_validityDate.month.toString().padLeft(2, '0')}/${_validityDate.year}',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Description
                TextFormField(
                  controller: _descCtrl,
                  decoration: _inputDeco('Description (optionnel)'),
                  maxLines: 3,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Lines ───────────────────────────────────────
            Container(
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Row(
                      children: [
                        const Text('Lignes',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF0A1628))),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addLine,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Ajouter'),
                          style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF722ED1)),
                        ),
                      ],
                    ),
                  ),
                  if (_lines.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                          'Aucune ligne. Appuyez sur "Ajouter" pour commencer.',
                          style: TextStyle(
                              color: Color(0xFF8A9BB0), fontSize: 13)),
                    )
                  else
                    ...List.generate(_lines.length, (i) {
                      final line = _lines[i];
                      return _LineCard(
                        index: i,
                        line: line,
                        onChanged: () => setState(() {}),
                        onDelete: () => _removeLine(i),
                      );
                    }),
                  if (_lines.isNotEmpty) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total HT',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0A1628))),
                          Text(_fmt(_totalHt),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Color(0xFF722ED1))),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF722ED1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Créer le devis',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF8A9BB0), fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFF0F4F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF722ED1), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF4D4F)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF4D4F), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
}

// ──────────────────────────────────────────────────────────
// Line card widget
// ──────────────────────────────────────────────────────────
class _LineCard extends StatefulWidget {
  final int index;
  final _LineItem line;
  final VoidCallback onChanged;
  final VoidCallback onDelete;

  const _LineCard({
    required this.index,
    required this.line,
    required this.onChanged,
    required this.onDelete,
  });

  @override
  State<_LineCard> createState() => _LineCardState();
}

class _LineCardState extends State<_LineCard> {
  late final TextEditingController _desigCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _unitCtrl;

  @override
  void initState() {
    super.initState();
    _desigCtrl = TextEditingController(text: widget.line.designation);
    _qtyCtrl = TextEditingController(
        text: widget.line.quantity.toStringAsFixed(2));
    _priceCtrl = TextEditingController(
        text: widget.line.unitPrice.toStringAsFixed(2));
    _unitCtrl = TextEditingController(text: widget.line.unitLabel);
  }

  @override
  void dispose() {
    _desigCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  void _update() {
    widget.line.designation = _desigCtrl.text;
    widget.line.quantity = double.tryParse(_qtyCtrl.text) ?? 1.0;
    widget.line.unitPrice = double.tryParse(_priceCtrl.text) ?? 0.0;
    widget.line.unitLabel =
        _unitCtrl.text.isEmpty ? 'u' : _unitCtrl.text;
    widget.onChanged();
  }

  String _fmt(double n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : n.toStringAsFixed(2);

  InputDecoration _deco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBDC8D4), fontSize: 13),
        filled: true,
        fillColor: const Color(0xFFF0F4F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF722ED1), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      );

  @override
  Widget build(BuildContext context) {
    final total = widget.line.quantity * widget.line.unitPrice;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF722ED1).withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Ligne ${widget.index + 1}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Color(0xFF722ED1))),
              const Spacer(),
              GestureDetector(
                onTap: widget.onDelete,
                child: const Icon(Icons.close_rounded,
                    size: 18, color: Color(0xFFFF4D4F)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Designation
          TextField(
            controller: _desigCtrl,
            onChanged: (_) => _update(),
            decoration: _deco('Désignation *'),
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Quantity
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _qtyCtrl,
                  onChanged: (_) => _update(),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _deco('Qté'),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              // Unit
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _unitCtrl,
                  onChanged: (_) => _update(),
                  decoration: _deco('Unité'),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              // Unit price
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _priceCtrl,
                  onChanged: (_) => _update(),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _deco('Prix unitaire'),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Total: ${_fmt(total)} DH',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF722ED1)),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Section card helper
// ──────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Container(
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
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF0A1628))),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      );
}
