class TicketSummary {
  final int id;
  final String title;
  final String description;
  final String type;
  final String priority;
  final String status;
  final String? assignedTo;
  final int? projectId;
  final String? projectName;
  final int commentCount;
  final String createdBy;
  final String createdAt;
  final String updatedAt;

  TicketSummary({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.priority,
    required this.status,
    this.assignedTo,
    this.projectId,
    this.projectName,
    required this.commentCount,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TicketSummary.fromJson(Map<String, dynamic> json) => TicketSummary(
        id: json['id'] as int,
        title: json['title'] as String,
        description: json['description'] as String,
        type: json['type'] as String,
        priority: json['priority'] as String,
        status: json['status'] as String,
        assignedTo: json['assignedTo'] as String?,
        projectId: json['projectId'] as int?,
        projectName: json['projectName'] as String?,
        commentCount: json['commentCount'] as int? ?? 0,
        createdBy: json['createdBy'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
        updatedAt: json['updatedAt'] as String? ?? '',
      );
}

class TicketDetail {
  final int id;
  final String title;
  final String description;
  final String type;
  final String priority;
  final String status;
  final String? assignedTo;
  final int? projectId;
  final String? projectName;
  final String? resolvedAt;
  final List<TicketComment> comments;
  final String createdBy;
  final String createdAt;
  final String updatedAt;

  TicketDetail({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.priority,
    required this.status,
    this.assignedTo,
    this.projectId,
    this.projectName,
    this.resolvedAt,
    required this.comments,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TicketDetail.fromJson(Map<String, dynamic> json) => TicketDetail(
        id: json['id'] as int,
        title: json['title'] as String,
        description: json['description'] as String,
        type: json['type'] as String,
        priority: json['priority'] as String,
        status: json['status'] as String,
        assignedTo: json['assignedTo'] as String?,
        projectId: json['projectId'] as int?,
        projectName: json['projectName'] as String?,
        resolvedAt: json['resolvedAt'] as String?,
        comments: (json['comments'] as List<dynamic>? ?? [])
            .map((e) => TicketComment.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdBy: json['createdBy'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
        updatedAt: json['updatedAt'] as String? ?? '',
      );
}

class TicketComment {
  final int id;
  final String content;
  final String createdBy;
  final String createdAt;

  TicketComment({
    required this.id,
    required this.content,
    required this.createdBy,
    required this.createdAt,
  });

  factory TicketComment.fromJson(Map<String, dynamic> json) => TicketComment(
        id: json['id'] as int,
        content: json['content'] as String,
        createdBy: json['createdBy'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
      );
}
