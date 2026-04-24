import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/achievement_model.dart';
import '../../data/repositories/achievements_repository.dart';

class AchievementsController extends StateNotifier<AsyncValue<List<AchievementModel>>> {
  AchievementsController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final AchievementsRepository _repo;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(AchievementModel achievement) async {
    await _repo.upsert(achievement);
    await load();
  }
}

