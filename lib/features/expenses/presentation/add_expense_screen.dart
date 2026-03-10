import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/expense.dart';
import '../../../features/projects/data/project_repository.dart';
import '../data/expense_repository.dart';

const _categories = [
  'MATERIAUX', 'MAIN_OEUVRE', 'MATERIEL', 'TRANSPORT', 'SOUS_TRAITANCE', 'AUTRE',
];

const _categoryLabels = {
  'MATERIAUX': 'Matériaux',
  'MAIN_OEUVRE': 'Main d\'œuvre',
  'MATERIEL': 'Matériel',
  'TRANSPORT': 'Transport',
  'SOUS_TRAITANCE': 'Sous-traitance',
  'AUTRE': 'Autre',
};

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _category = 'MATERIAUX';
  DateTime _date = DateTime.now();
  int? _projectId;
  File? _receipt;
  bool _saving = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) setState(() => _receipt = File(picked.path));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(apiClientProvider);
      final expense = Expense(
        description: _descCtrl.text.trim(),
        category: _category,
        amount: double.parse(_amountCtrl.text.trim()),
        date: DateFormat('yyyy-MM-dd').format(_date),
        projectId: _projectId,
      );
      await createExpense(api, expense, _receipt?.path);
      if (mounted) {
        ref.invalidate(expensesProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Dépense ajoutée avec succès'),
            ]),
            backgroundColor: const Color(0xFF52C41A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: const Color(0xFFFF4D4F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecor(String label, {IconData? prefix}) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF8A9BB0)),
        prefixIcon: prefix != null ? Icon(prefix, color: const Color(0xFF1677FF), size: 20) : null,
        filled: true,
        fillColor: const Color(0xFFF5F8FF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1677FF), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF4D4F), width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF4D4F), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0A1628),
        elevation: 0,
        title: const Text('Nouvelle dépense', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _saving ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF1677FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Card 1: Informations principales
            _SectionCard(
              title: 'Informations',
              icon: Icons.info_outline_rounded,
              children: [
                TextFormField(
                  controller: _descCtrl,
                  decoration: _inputDecor('Description *', prefix: Icons.edit_outlined),
                  style: const TextStyle(fontSize: 15),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Requis' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: _inputDecor('Montant (DH) *', prefix: Icons.paid_outlined),
                  style: const TextStyle(fontSize: 15),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Requis';
                    if (double.tryParse(v.trim()) == null) return 'Montant invalide';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: _inputDecor('Catégorie', prefix: Icons.category_outlined),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(_categoryLabels[c] ?? c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Card 2: Date & Projet
            _SectionCard(
              title: 'Date & Projet',
              icon: Icons.calendar_today_outlined,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(primary: Color(0xFF1677FF)),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F8FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, color: Color(0xFF1677FF), size: 20),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Date', style: TextStyle(fontSize: 12, color: Color(0xFF8A9BB0))),
                            Text(DateFormat('dd/MM/yyyy').format(_date),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0A1628))),
                          ],
                        ),
                        const Spacer(),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A9BB0)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                projects.when(
                  loading: () => const LinearProgressIndicator(color: Color(0xFF1677FF)),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (list) => DropdownButtonFormField<int?>(
                    value: _projectId,
                    isExpanded: true,
                    decoration: _inputDecor('Projet (optionnel)', prefix: Icons.folder_outlined),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('— Aucun —')),
                      ...list.map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name, overflow: TextOverflow.ellipsis, maxLines: 1),
                          )),
                    ],
                    onChanged: (v) => setState(() => _projectId = v),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Card 3: Reçu
            _SectionCard(
              title: 'Justificatif',
              icon: Icons.attach_file_rounded,
              children: [
                if (_receipt != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_receipt!, height: 180, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _receipt = null),
                    icon: const Icon(Icons.delete_outline, color: Color(0xFFFF4D4F)),
                    label: const Text('Supprimer', style: TextStyle(color: Color(0xFFFF4D4F))),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFF4D4F)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: _ReceiptButton(
                          icon: Icons.camera_alt_rounded,
                          label: 'Photo',
                          onTap: () => _pickImage(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ReceiptButton(
                          icon: Icons.photo_library_rounded,
                          label: 'Galerie',
                          onTap: () => _pickImage(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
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
                Icon(icon, color: const Color(0xFF1677FF), size: 18),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0A1628))),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      );
}

class _ReceiptButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ReceiptButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F8FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF1677FF).withAlpha(60)),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF1677FF), size: 28),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(color: Color(0xFF1677FF), fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}
