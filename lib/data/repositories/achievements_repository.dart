import 'package:hive/hive.dart';

import '../database/hive_boxes.dart';
import '../models/achievement_model.dart';

class AchievementsRepository {
  AchievementsRepository(this._box);

  final Box<dynamic> _box;

  factory AchievementsRepository.hive() => AchievementsRepository(Hive.box<dynamic>(HiveBoxes.achievements));

  List<AchievementModel> getAll() {
    final items = _box.values
        .whereType<Map>()
        .map((e) => AchievementModel.fromJson(Map<dynamic, dynamic>.from(e)))
        .toList();
    items.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return items;
  }

  Future<void> upsert(AchievementModel achievement) async {
    await _box.put(achievement.id, achievement.toJson());
  }
}

