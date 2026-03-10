class Quote {
  final int id;
  final String number;
  final String status;
  final String clientName;
  final double totalTtc;
  final String validityDate;
  final String subject;
  final String? pdfUrl;

  Quote({
    required this.id,
    required this.number,
    required this.status,
    required this.clientName,
    required this.totalTtc,
    required this.validityDate,
    required this.subject,
    this.pdfUrl,
  });

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
        id: json['id'],
        number: json['number'],
        status: json['status'],
        clientName: json['clientName'],
        totalTtc: (json['totalTtc'] as num).toDouble(),
        validityDate: json['validityDate'],
        subject: json['subject'],
        pdfUrl: json['pdfUrl'],
      );
}
