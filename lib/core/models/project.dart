class Project {
  final int id;
  final String name;
  final String status;
  final String? description;
  final String? clientName;
  final double? budget;
  final String? startDate;
  final String? endDate;

  Project({
    required this.id,
    required this.name,
    required this.status,
    this.description,
    this.clientName,
    this.budget,
    this.startDate,
    this.endDate,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'],
        name: json['name'],
        status: json['status'],
        description: json['description'],
        clientName: json['clientName'],
        budget: (json['budget'] as num?)?.toDouble(),
        startDate: json['startDate'],
        endDate: json['endDate'],
      );
}
