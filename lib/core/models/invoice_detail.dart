class InvoiceDetail {
  final int id;
  final String number;
  final String status;
  final String clientName;
  final String subject;
  final String issueDate;
  final String? dueDate;
  final String? projectName;
  final String? quoteNumber;
  final String invoiceType;
  final double paidAmount;
  final double remainingAmount;
  final List<InvoiceLineDetail> lines;
  final InvoiceTotals totals;
  final List<InvoicePaymentDetail> payments;
  final String? pdfUrl;

  InvoiceDetail({
    required this.id,
    required this.number,
    required this.status,
    required this.clientName,
    required this.subject,
    required this.issueDate,
    this.dueDate,
    this.projectName,
    this.quoteNumber,
    required this.invoiceType,
    required this.paidAmount,
    required this.remainingAmount,
    required this.lines,
    required this.totals,
    required this.payments,
    this.pdfUrl,
  });

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) => InvoiceDetail(
        id: json['id'],
        number: json['number'],
        status: json['status'],
        clientName: json['clientName'] ?? '',
        subject: json['subject'] ?? '',
        issueDate: json['issueDate'] ?? '',
        dueDate: json['dueDate'],
        projectName: json['projectName'],
        quoteNumber: json['quoteNumber'],
        invoiceType: json['invoiceType'] ?? 'FULL',
        paidAmount: (json['paidAmount'] as num? ?? 0).toDouble(),
        remainingAmount: (json['remainingAmount'] as num? ?? 0).toDouble(),
        lines: ((json['lines'] as List<dynamic>?) ?? [])
            .map((e) => InvoiceLineDetail.fromJson(e as Map<String, dynamic>))
            .toList(),
        totals: InvoiceTotals.fromJson(json['totals'] as Map<String, dynamic>? ?? {}),
        payments: ((json['payments'] as List<dynamic>?) ?? [])
            .map((e) => InvoicePaymentDetail.fromJson(e as Map<String, dynamic>))
            .toList(),
        pdfUrl: json['pdfUrl'],
      );
}

class InvoiceLineDetail {
  final int id;
  final int lineOrder;
  final String lineType;
  final String? designation;
  final double? quantity;
  final double? unitPrice;
  final String? unitLabel;
  final double lineTotal;

  InvoiceLineDetail({
    required this.id,
    required this.lineOrder,
    required this.lineType,
    this.designation,
    this.quantity,
    this.unitPrice,
    this.unitLabel,
    required this.lineTotal,
  });

  factory InvoiceLineDetail.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    return InvoiceLineDetail(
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

class InvoiceTotals {
  final double totalHt;
  final double taxTotal;
  final double totalTtc;

  InvoiceTotals({required this.totalHt, required this.taxTotal, required this.totalTtc});

  factory InvoiceTotals.fromJson(Map<String, dynamic> json) => InvoiceTotals(
        totalHt: (json['totalHt'] as num? ?? 0).toDouble(),
        taxTotal: (json['taxTotal'] as num? ?? 0).toDouble(),
        totalTtc: (json['totalTtc'] as num? ?? 0).toDouble(),
      );
}

class InvoicePaymentDetail {
  final int id;
  final double amount;
  final String paymentDate;
  final String paymentMethod;
  final String? reference;

  InvoicePaymentDetail({
    required this.id,
    required this.amount,
    required this.paymentDate,
    required this.paymentMethod,
    this.reference,
  });

  factory InvoicePaymentDetail.fromJson(Map<String, dynamic> json) => InvoicePaymentDetail(
        id: json['id'],
        amount: (json['amount'] as num).toDouble(),
        paymentDate: json['paymentDate'] ?? '',
        paymentMethod: json['paymentMethod'] ?? '',
        reference: json['reference'],
      );
}
