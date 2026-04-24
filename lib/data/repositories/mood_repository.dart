import 'package:hive/hive.dart';

import '../database/hive_boxes.dart';
import '../models/mood_log_model.dart';

class MoodRepository {
  MoodRepository(this._moodsBox);

  final Box<dynamic> _moodsBox;

  factory MoodRepository.hive() => MoodRepository(Hive.box<dynamic>(HiveBoxes.moods));

  List<MoodLogModel> getAll() {
    final items = _moodsBox.values.whereType<Map>().map((e) => MoodLogModel.fromJson(Map<dynamic, dynamic>.from(e))).toList();
    items.sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return items;
  }

  MoodLogModel? getByDateKey(String dateKey) {
    final raw = _moodsBox.get(dateKey);
    if (raw is! Map) return null;
    return MoodLogModel.fromJson(Map<dynamic, dynamic>.from(raw));
  }

  Future<void> upsert(MoodLogModel log) async {
    await _moodsBox.put(log.dateKey, log.toJson());
  }
}

