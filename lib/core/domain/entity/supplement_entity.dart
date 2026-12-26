import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:nutrimane/core/utils/hive_db_provider.dart';
import 'package:nutrimane/core/utils/id_generator.dart';

/// One supplement the user takes, with its dose, the time of day it belongs
/// to, and the days it has already been checked off on.
class SupplementEntity {
  final String id;
  final String name;
  final double dose;
  final String unit;
  final String timeOfDay;

  /// Days already checked off, keyed by `yyyy-mm-dd` so the list works
  /// offline and across time zones without a server round trip.
  final Set<String> takenDays;

  const SupplementEntity({
    required this.id,
    required this.name,
    required this.dose,
    required this.unit,
    required this.timeOfDay,
    required this.takenDays,
  });

  SupplementEntity.empty()
      : id = IdGenerator.getUniqueID(),
        name = '',
        dose = 1,
        unit = 'pill',
        timeOfDay = 'morning',
        takenDays = const {};

  bool takenOn(DateTime day) =>
      takenDays.contains(_dayKey(day));

  SupplementEntity toggleDay(DateTime day) {
    final key = _dayKey(day);
    final days = {...takenDays};
    if (!days.remove(key)) days.add(key);
    return SupplementEntity(
      id: id,
      name: name,
      dose: dose,
      unit: unit,
      timeOfDay: timeOfDay,
      takenDays: days,
    );
  }

  SupplementEntity copyWith({
    String? name,
    double? dose,
    String? unit,
    String? timeOfDay,
    Set<String>? takenDays,
  }) =>
      SupplementEntity(
        id: id,
        name: name ?? this.name,
        dose: dose ?? this.dose,
        unit: unit ?? this.unit,
        timeOfDay: timeOfDay ?? this.timeOfDay,
        takenDays: takenDays ?? this.takenDays,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dose': dose,
        'unit': unit,
        'timeOfDay': timeOfDay,
        'takenDays': takenDays.toList(growable: false),
      };

  factory SupplementEntity.fromJson(Map<String, dynamic> json) =>
      SupplementEntity(
        id: json['id'] as String,
        name: json['name'] as String,
        dose: (json['dose'] as num).toDouble(),
        unit: json['unit'] as String,
        timeOfDay: json['timeOfDay'] as String,
        takenDays: {
          for (final day in (json['takenDays'] as List? ?? const []))
            if (day is String) day,
        },
      );

  static String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

/// Stores supplements in their own encrypted Hive box, one JSON record per
/// row. The box is per-profile, so each person's supplement list is private
/// to them.
class SupplementRepository extends ChangeNotifier {
  final HiveDBProvider _db;

  SupplementRepository(this._db);

  List<SupplementEntity> get supplements {
    final box = _db.supplementBox;
    return [
      for (final record in box.values)
        SupplementEntity.fromJson(
          jsonDecode(record) as Map<String, dynamic>,
        ),
    ]..sort((a, b) => a.timeOfDay.compareTo(b.timeOfDay));
  }

  Future<void> add(SupplementEntity supplement) async {
    final box = _db.supplementBox;
    await box.put(supplement.id, jsonEncode(supplement.toJson()));
    notifyListeners();
  }

  Future<void> update(SupplementEntity supplement) async {
    final box = _db.supplementBox;
    await box.put(supplement.id, jsonEncode(supplement.toJson()));
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final box = _db.supplementBox;
    await box.delete(id);
    notifyListeners();
  }

  Future<void> toggleTaken(SupplementEntity supplement, DateTime day) async {
    final updated = supplement.toggleDay(day);
    await update(updated);
  }
}
