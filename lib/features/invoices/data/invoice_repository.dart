import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/invoice.dart';
import '../../../core/models/invoice_detail.dart';

final invoicesProvider = FutureProvider<List<Invoice>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/invoices', params: {'size': '100'});
  final data = response.data as Map<String, dynamic>;
  final content = data['content'] as List<dynamic>;
  return content.map((e) => Invoice.fromJson(e as Map<String, dynamic>)).toList();
});

final invoiceDetailProvider = FutureProvider.family<InvoiceDetail, int>((ref, id) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/invoices/$id');
  return InvoiceDetail.fromJson(response.data as Map<String, dynamic>);
});
