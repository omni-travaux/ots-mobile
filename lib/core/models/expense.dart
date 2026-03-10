class Expense {
  final int? id;
  final String description;
  final String category;
  final double amount;
  final String date;
  final int? projectId;
  final String? projectName;
  final String? receiptPath;

  Expense({
    this.id,
    required this.description,
    required this.category,
    required this.amount,
    required this.date,
    this.projectId,
    this.projectName,
    this.receiptPath,
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'],
        description: json['description'],
        category: json['category'],
        amount: (json['amount'] as num).toDouble(),
        date: json['date'],
        projectId: json['projectId'],
        projectName: json['projectName'],
        receiptPath: json['receiptUrl'],
      );

  Map<String, dynamic> toJson() => {
        'description': description,
        'category': category,
        'amount': amount,
        'date': date,
        if (projectId != null) 'projectId': projectId,
      };
}
