class Deck {
  final String id;
  String name;
  String description;
  final DateTime createdAt;
  String category;
  String courseId;

  Deck({
    required this.id,
    required this.name,
    this.description = '',
    required this.createdAt,
    this.category = 'Uncategorized',
    this.courseId = '',
  });

  factory Deck.fromJson(Map<String, dynamic> j) => Deck(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        category: j['category'] as String? ?? 'Uncategorized',
        courseId: j['courseId'] as String? ?? '',
      );
}
