import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/mood_log_model.dart';
import '../../data/repositories/mood_repository.dart';

class MoodController extends StateNotifier<AsyncValue<List<MoodLogModel>>> {
  MoodController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final MoodRepository _repo;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(MoodLogModel log) async {
    await _repo.upsert(log);
    await load();
  }
}

