class QuoteDetail {
  final int id;
  final String number;
  final String status;
  final String clientName;
  final String subject;
  final String validityDate;
  final String? projectName;
  final String? description;
  final List<QuoteLineDetail> lines;
  final QuoteTotals totals;
  final String? pdfUrl;

  QuoteDetail({
    required this.id,
    required this.number,
    required this.status,
    required this.clientName,
    required this.subject,
    required this.validityDate,
    this.projectName,
    this.description,
    required this.lines,
    required this.totals,
    this.pdfUrl,
  });

  factory QuoteDetail.fromJson(Map<String, dynamic> json) => QuoteDetail(
        id: json['id'],
        number: json['number'],
        status: json['status'],
        clientName: json['clientName'] ?? '',
        subject: json['subject'] ?? '',
        validityDate: json['validityDate'] ?? '',
        projectName: json['projectName'],
        description: json['description'],
        lines: ((json['lines'] as List<dynamic>?) ?? [])
            .map((e) => QuoteLineDetail.fromJson(e as Map<String, dynamic>))
            .toList(),
        totals: QuoteTotals.fromJson(json['totals'] as Map<String, dynamic>? ?? {}),
        pdfUrl: json['pdfUrl'],
      );
}

class QuoteLineDetail {
  final int id;
  final int lineOrder;
  final String lineType;
  final String? designation;
  final double? quantity;
  final double? unitPrice;
  final String? unitLabel;
  final double lineTotal;

  QuoteLineDetail({
    required this.id,
    required this.lineOrder,
    required this.lineType,
    this.designation,
    this.quantity,
    this.unitPrice,
    this.unitLabel,
    required this.lineTotal,
  });

  factory QuoteLineDetail.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    return QuoteLineDetail(
      id: json['id'],
      lineOrder: json['lineOrder'] ?? 0,
      lineType: json['lineType'] ?? 'PRODUCT',
      designation: product?['designation'] as String?,
      quantity: product != null ? (product['quantity'] as num?)?.toDouble() : null,
      unitPrice: product != null ? (product['unitPrice'] as num?)?.toDouble() : null,
      unitLabel: product?['unitLabel'] as String?,
      lineTotal: (json['lineTotal'] as num? ?? 0).toDouble(),
    );
  }
}

class QuoteTotals {
  final double totalHt;
  final double taxTotal;
  final double totalTtc;

  QuoteTotals({required this.totalHt, required this.taxTotal, required this.totalTtc});

  factory QuoteTotals.fromJson(Map<String, dynamic> json) => QuoteTotals(
        totalHt: (json['totalHt'] as num? ?? 0).toDouble(),
        taxTotal: (json['taxTotal'] as num? ?? 0).toDouble(),
        totalTtc: (json['totalTtc'] as num? ?? 0).toDouble(),
      );
}
