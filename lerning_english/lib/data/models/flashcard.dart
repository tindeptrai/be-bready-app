class Flashcard {
  final String id;
  final String deckId;
  String front;
  String back;
  String example;
  String? imageUrl;
  int repetition;
  double easeFactor;
  int interval;
  DateTime dueDate;
  int level;
  bool skipped;
  int forgotCount;
  DateTime? firstSeenDate;

  Flashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    this.example = '',
    this.imageUrl,
    this.repetition = 0,
    this.easeFactor = 2.5,
    this.interval = 1,
    required this.dueDate,
    this.level = 0,
    this.skipped = false,
    this.forgotCount = 0,
    this.firstSeenDate,
  });

  factory Flashcard.fromJson(Map<String, dynamic> j) => Flashcard(
        // study/queue trả về 'cardId', catalog trả về 'id'
        id: (j['cardId'] ?? j['id']) as String,
        deckId: j['deckId'] as String? ?? '',
        front: j['front'] as String,
        back: j['back'] as String,
        example: j['example'] as String? ?? '',
        imageUrl: j['imageUrl'] as String?,
        repetition: (j['repetition'] as num?)?.toInt() ?? 0,
        easeFactor: (j['easeFactor'] as num?)?.toDouble() ?? 2.5,
        interval: (j['interval'] as num?)?.toInt() ?? 1,
        dueDate: DateTime.tryParse(j['dueDate'] as String? ?? '') ?? DateTime.now(),
        level: (j['level'] as num?)?.toInt() ?? 0,
        skipped: j['skipped'] as bool? ?? false,
        forgotCount: (j['forgotCount'] as num?)?.toInt() ?? 0,
        firstSeenDate: j['firstSeenDate'] != null
            ? DateTime.tryParse(j['firstSeenDate'] as String)
            : null,
      );
}

extension FlashcardLevel on Flashcard {
  bool get isLearned => level >= 1;
  bool get isMastered => level >= 5;
}
