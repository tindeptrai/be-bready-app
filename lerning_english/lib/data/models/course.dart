class Course {
  final String id;
  String name;
  String description;
  final DateTime createdAt;

  Course({
    required this.id,
    required this.name,
    this.description = '',
    required this.createdAt,
  });

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}
