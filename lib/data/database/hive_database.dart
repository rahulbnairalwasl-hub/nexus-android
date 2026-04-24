import 'package:hive_flutter/hive_flutter.dart';

import 'hive_boxes.dart';

class HiveDatabase {
  HiveDatabase._();

  static final HiveDatabase instance = HiveDatabase._();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    await Hive.initFlutter();
    await Future.wait(<Future<void>>[
      Hive.openBox(HiveBoxes.sections),
      Hive.openBox(HiveBoxes.entries),
      Hive.openBox(HiveBoxes.reminders),
      Hive.openBox(HiveBoxes.tags),
      Hive.openBox(HiveBoxes.moods),
      Hive.openBox(HiveBoxes.achievements),
    ]);

    _initialized = true;
  }

  Box<dynamic> box(String name) => Hive.box<dynamic>(name);
}

