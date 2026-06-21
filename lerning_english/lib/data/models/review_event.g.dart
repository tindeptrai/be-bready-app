// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_event.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ReviewEventAdapter extends TypeAdapter<ReviewEvent> {
  @override
  final int typeId = 4;

  @override
  ReviewEvent read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ReviewEvent(
      clientEventId: fields[0] as String,
      cardId: fields[1] as String,
      known: fields[2] as bool,
      practiceMode: fields[3] as bool,
      answeredAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ReviewEvent obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.clientEventId)
      ..writeByte(1)
      ..write(obj.cardId)
      ..writeByte(2)
      ..write(obj.known)
      ..writeByte(3)
      ..write(obj.practiceMode)
      ..writeByte(4)
      ..write(obj.answeredAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewEventAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
