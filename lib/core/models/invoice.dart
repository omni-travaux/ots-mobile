class Invoice {
  final int id;
  final String number;
  final String status;
  final String clientName;
  final double totalTtc;
  final String issueDate;
  final String? dueDate;

  Invoice({
    required this.id,
    required this.number,
    required this.status,
    required this.clientName,
    required this.totalTtc,
    required this.issueDate,
    this.dueDate,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: json['id'],
        number: json['number'],
        status: json['status'],
        clientName: json['clientName'],
        totalTtc: (json['totalTtc'] as num).toDouble(),
        issueDate: json['issueDate'],
        dueDate: json['dueDate'],
      );
}
