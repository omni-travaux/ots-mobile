import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/quote_detail.dart';

final quotesProvider = FutureProvider<List<Quote>>((ref) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/quotes', params: {'size': '100'});
  final data = response.data as Map<String, dynamic>;
  final content = data['content'] as List<dynamic>;
  return content.map((e) => Quote.fromJson(e as Map<String, dynamic>)).toList();
});

final quoteDetailProvider = FutureProvider.family<QuoteDetail, int>((ref, id) async {
  final api = ref.read(apiClientProvider);
  final response = await api.get('/quotes/$id');
  return QuoteDetail.fromJson(response.data as Map<String, dynamic>);
});
