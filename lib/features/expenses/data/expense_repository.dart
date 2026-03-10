import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/expense.dart';

final expensesProvider = FutureProvider<List<Expense>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/expenses', params: {'size': '100'});
  final data = response.data as Map<String, dynamic>;
  final content = data['content'] as List<dynamic>;
  return content.map((e) => Expense.fromJson(e as Map<String, dynamic>)).toList();
});

Future<void> createExpense(
  ApiClient api,
  Expense expense,
  String? imagePath,
) async {
  final formData = FormData.fromMap({
    'part': MultipartFile.fromString(
      expenseToJson(expense),
      contentType: DioMediaType('application', 'json'),
    ),
    if (imagePath != null)
      'receipt': await MultipartFile.fromFile(imagePath),
  });
  await api.postMultipart('/expenses', formData);
}

String expenseToJson(Expense expense) {
  final map = expense.toJson();
  return map.entries.map((e) => '"${e.key}":${_encodeValue(e.value)}').join(',');
}

String _encodeValue(dynamic v) {
  if (v is String) return '"$v"';
  return '$v';
}
