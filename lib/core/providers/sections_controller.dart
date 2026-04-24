import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/section_model.dart';
import '../../data/repositories/sections_repository.dart';

class SectionsController extends StateNotifier<AsyncValue<List<SectionModel>>> {
  SectionsController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final SectionsRepository _repo;

  Future<void> load({bool includeArchived = false}) async {
    state = const AsyncValue.loading();
    try {
      final items = _repo.getAll(includeArchived: includeArchived);
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(SectionModel section) async {
    await _repo.upsert(section);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> archive(String id, bool archived) async {
    await _repo.archive(id, archived);
    await load();
  }

  Future<void> reorder(List<SectionModel> ordered) async {
    await _repo.reorder(ordered);
    await load();
  }

  Future<void> seedIfEmpty(String profession) async {
    await _repo.seedProfessionTemplatesIfEmpty(profession);
    await load();
  }
}

