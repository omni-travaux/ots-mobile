import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/ticket.dart';

final ticketsProvider = FutureProvider<List<TicketSummary>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/tickets');
  final list = response.data as List<dynamic>;
  return list.map((e) => TicketSummary.fromJson(e as Map<String, dynamic>)).toList();
});

final myTicketsProvider = FutureProvider<List<TicketSummary>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/tickets', params: {'mine': 'true'});
  final list = response.data as List<dynamic>;
  return list.map((e) => TicketSummary.fromJson(e as Map<String, dynamic>)).toList();
});

final ticketDetailProvider = FutureProvider.family<TicketDetail, int>((ref, id) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/tickets/$id');
  return TicketDetail.fromJson(response.data as Map<String, dynamic>);
});

Future<TicketDetail> createTicket(
  ApiClient api, {
  required String title,
  required String description,
  required String type,
  required String priority,
  int? projectId,
}) async {
  final response = await api.post('/tickets', data: {
    'title': title,
    'description': description,
    'type': type,
    'priority': priority,
    if (projectId != null) 'projectId': projectId,
  });
  return TicketDetail.fromJson(response.data as Map<String, dynamic>);
}

Future<TicketDetail> updateTicket(
  ApiClient api, {
  required int ticketId,
  required String title,
  required String description,
  required String type,
  required String priority,
  required String status,
  String? assignedTo,
  int? projectId,
}) async {
  final response = await api.put('/tickets/$ticketId', data: {
    'title': title,
    'description': description,
    'type': type,
    'priority': priority,
    'status': status,
    'assignedTo': assignedTo,
    'projectId': projectId,
  });
  return TicketDetail.fromJson(response.data as Map<String, dynamic>);
}

Future<TicketDetail> addComment(ApiClient api, int ticketId, String content) async {
  final response = await api.post('/tickets/$ticketId/comments', data: {'content': content});
  return TicketDetail.fromJson(response.data as Map<String, dynamic>);
}

Future<void> deleteTicket(ApiClient api, int ticketId) async {
  await api.delete('/tickets/$ticketId');
}
