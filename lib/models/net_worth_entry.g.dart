// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'net_worth_entry.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class NetWorthEntryAdapter extends TypeAdapter<NetWorthEntry> {
  @override
  final int typeId = 5;

  @override
  NetWorthEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return NetWorthEntry(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      cashInHand: fields[2] as double,
      savings: fields[3] as double,
      otherAssets: fields[4] as double,
      loans: fields[5] as double,
      otherLiabilities: fields[6] as double,
      notes: fields[7] as String,
      assetsMap: (fields[8] as Map?)?.cast<String, double>(),
      liabilitiesMap: (fields[9] as Map?)?.cast<String, double>(),
    );
  }

  @override
  void write(BinaryWriter writer, NetWorthEntry obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.cashInHand)
      ..writeByte(3)
      ..write(obj.savings)
      ..writeByte(4)
      ..write(obj.otherAssets)
      ..writeByte(5)
      ..write(obj.loans)
      ..writeByte(6)
      ..write(obj.otherLiabilities)
      ..writeByte(7)
      ..write(obj.notes)
      ..writeByte(8)
      ..write(obj.assetsMap)
      ..writeByte(9)
      ..write(obj.liabilitiesMap);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetWorthEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
