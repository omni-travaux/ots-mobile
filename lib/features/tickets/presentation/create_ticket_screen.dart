import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/ticket_repository.dart';
import '../../../core/api/api_provider.dart';
import '../../../features/projects/data/project_repository.dart';

const _types = ['BUG', 'REMARK', 'FEATURE_REQUEST', 'QUESTION'];
const _priorities = ['LOW', 'MEDIUM', 'HIGH', 'CRITICAL'];

const _typeLabel = {
  'BUG': 'Bug',
  'REMARK': 'Remarque',
  'FEATURE_REQUEST': 'Demande de fonctionnalité',
  'QUESTION': 'Question',
};

const _priorityLabel = {
  'LOW': 'Faible',
  'MEDIUM': 'Moyen',
  'HIGH': 'Élevé',
  'CRITICAL': 'Critique',
};

class CreateTicketScreen extends ConsumerStatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _type = 'BUG';
  String _priority = 'MEDIUM';
  int? _projectId;
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(apiClientProvider);
      final ticket = await createTicket(
        api,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        type: _type,
        priority: _priority,
        projectId: _projectId,
      );
      ref.invalidate(ticketsProvider);
      ref.invalidate(myTicketsProvider);
      if (mounted) {
        context.pop();
        context.push('/tickets/${ticket.id}');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Erreur: $e'),
        backgroundColor: const Color(0xFFFF4D4F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0A1628),
        elevation: 0,
        title: const Text('Nouveau ticket',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          TextButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Envoyer',
                    style: TextStyle(
                        color: Color(0xFF1677FF), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FieldCard(
                child: TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Titre *',
                    border: InputBorder.none,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null,
                ),
              ),
              const SizedBox(height: 12),
              _FieldCard(
                child: TextFormField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    border: InputBorder.none,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null,
                ),
              ),
              const SizedBox(height: 12),
              _FieldCard(
                child: DropdownButtonFormField<String>(
                  value: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: 'Type', border: InputBorder.none),
                  items: _types
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text(_typeLabel[t] ?? t)))
                      .toList(),
                  onChanged: (v) => setState(() => _type = v!),
                ),
              ),
              const SizedBox(height: 12),
              _FieldCard(
                child: DropdownButtonFormField<String>(
                  value: _priority,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: 'Priorité', border: InputBorder.none),
                  items: _priorities
                      .map((p) => DropdownMenuItem(
                          value: p, child: Text(_priorityLabel[p] ?? p)))
                      .toList(),
                  onChanged: (v) => setState(() => _priority = v!),
                ),
              ),
              const SizedBox(height: 12),
              _FieldCard(
                child: projectsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                        child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))),
                  ),
                  error: (_, __) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Projets indisponibles',
                        style: TextStyle(color: Color(0xFF8A9BB0))),
                  ),
                  data: (projects) => DropdownButtonFormField<int?>(
                    value: _projectId,
                    decoration: const InputDecoration(
                        labelText: 'Projet (optionnel)',
                        border: InputBorder.none),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('— Aucun projet —')),
                      ...projects.map((p) => DropdownMenuItem<int?>(
                          value: p.id, child: Text(p.name))),
                    ],
                    onChanged: (v) => setState(() => _projectId = v),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  final Widget child;
  const _FieldCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
