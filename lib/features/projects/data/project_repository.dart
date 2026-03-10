import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/project.dart';

final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/projects', params: {'size': '100'});
  final data = response.data as Map<String, dynamic>;
  final content = data['content'] as List<dynamic>;
  return content.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList();
});

final projectByIdProvider =
    FutureProvider.family<Project, int>((ref, id) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/projects/$id');
  return Project.fromJson(response.data as Map<String, dynamic>);
});

final projectQuotesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, int>((ref, projectId) async {
  final api = ref.read(apiClientProvider);
  final resp =
      await api.get('/quotes', params: {'projectId': '$projectId', 'size': '50'});
  final data = resp.data as Map<String, dynamic>;
  return ((data['content'] as List?) ?? []).cast<Map<String, dynamic>>();
});

final projectInvoicesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, int>((ref, projectId) async {
  final api = ref.read(apiClientProvider);
  final resp =
      await api.get('/invoices', params: {'projectId': '$projectId', 'size': '50'});
  final data = resp.data as Map<String, dynamic>;
  return ((data['content'] as List?) ?? []).cast<Map<String, dynamic>>();
});

final projectExpensesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, int>((ref, projectId) async {
  final api = ref.read(apiClientProvider);
  final resp =
      await api.get('/expenses', params: {'projectId': '$projectId', 'size': '50'});
  final data = resp.data as Map<String, dynamic>;
  return ((data['content'] as List?) ?? []).cast<Map<String, dynamic>>();
});
