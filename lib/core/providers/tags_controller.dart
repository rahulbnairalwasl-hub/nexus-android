import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/tag_model.dart';
import '../../data/repositories/tags_repository.dart';

class TagsController extends StateNotifier<AsyncValue<List<TagModel>>> {
  TagsController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final TagsRepository _repo;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(TagModel tag) async {
    await _repo.upsert(tag);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }
}

