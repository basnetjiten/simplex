class TodoModel {
  final int? id;
  final String title;
  final String? description;
  final bool completed;
  final DateTime createdAt;

  const TodoModel({
    this.id,
    required this.title,
    this.description,
    required this.completed,
    required this.createdAt,
  });

  factory TodoModel.fromJson(Map<String, dynamic> json) => TodoModel(
    id: json['id'] as int?,
    title: json['title'] as String,
    description: json['description'] as String?,
    completed: json['completed'] as bool? ?? false,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'completed': completed,
  };

  TodoModel copyWith({
    int? id,
    String? title,
    String? description,
    bool? completed,
    DateTime? createdAt,
  }) => TodoModel(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    completed: completed ?? this.completed,
    createdAt: createdAt ?? this.createdAt,
  );
}
