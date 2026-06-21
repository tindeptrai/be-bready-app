import 'package:hive/hive.dart';

part 'review_event.g.dart';

@HiveType(typeId: 4)
class ReviewEvent extends HiveObject {
  @HiveField(0)
  String clientEventId;

  @HiveField(1)
  String cardId;

  @HiveField(2)
  bool known;

  @HiveField(3)
  bool practiceMode;

  @HiveField(4)
  DateTime answeredAt;

  ReviewEvent({
    required this.clientEventId,
    required this.cardId,
    required this.known,
    required this.practiceMode,
    required this.answeredAt,
  });
}
