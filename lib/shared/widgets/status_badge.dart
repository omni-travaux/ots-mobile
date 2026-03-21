import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _resolve(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  (String, Color) _resolve(String status) => switch (status) {
        'DRAFT' => ('Brouillon', Colors.grey),
        'SENT' => ('Envoyé', Colors.blue),
        'ACCEPTED' => ('Accepté', Colors.green),
        'REJECTED' => ('Refusé', Colors.red),
        'EXPIRED' => ('Expiré', Colors.orange),
        'PAID' => ('Payée', Colors.green),
        'PARTIALLY_PAID' => ('Part. payée', Colors.teal),
        'OVERDUE' => ('En retard', Colors.red),
        'CANCELLED' => ('Annulée', Colors.grey),
        'IN_PROGRESS' => ('En cours', Colors.blue),
        'COMPLETED' => ('Terminé', Colors.green),
        'ON_HOLD' => ('En pause', Colors.orange),
        'OPEN' => ('Ouvert', Colors.blue),
        'RESOLVED' => ('Résolu', Colors.green),
        'CLOSED' => ('Fermé', Colors.grey),
        _ => (status, Colors.grey),
      };
}
