class Task {
  final String id;
  final String title;
  final String body;
  final String priority;
  final String userId;
  final DateTime createdAt;

  Task({
    required this.id,
    required this.title,
    required this.body,
    required this.priority,
    required this.userId,
    required this.createdAt,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      priority: json['priority'] as String,
      userId: json['user_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'priority': priority,
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'title': title,
      'body': body,
      'priority': priority,
      'user_id': userId,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {'title': title, 'body': body, 'priority': priority};
  }
}
