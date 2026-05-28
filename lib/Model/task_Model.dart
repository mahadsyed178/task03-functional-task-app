// lib/models/task.dart

class Task {
  final String id;
  String title;
  String? description;
  bool isCompleted;
  final DateTime createdAt;
  Priority priority;

  Task({
    required this.id,
    required this.title,
    this.description,
    this.isCompleted = false,
    required this.createdAt,
    this.priority = Priority.medium,
  });

  // ── Serialization ──────────────────────────────────────────

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description ?? '',
    'isCompleted': isCompleted,
    'createdAt': createdAt.toIso8601String(),
    'priority': priority.index,
  };

  factory Task.fromMap(Map<String, dynamic> map) => Task(
    id: map['id'] as String,
    title: map['title'] as String,
    description: (map['description'] as String).isEmpty
        ? null
        : map['description'] as String,
    isCompleted: map['isCompleted'] as bool,
    createdAt: DateTime.parse(map['createdAt'] as String),
    priority: Priority.values[map['priority'] as int],
  );

  Task copyWith({
    String? title,
    String? description,
    bool? isCompleted,
    Priority? priority,
  }) =>
      Task(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt,
        priority: priority ?? this.priority,
      );
}

enum Priority { low, medium, high }