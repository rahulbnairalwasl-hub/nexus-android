import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/entry_model.dart';
import '../../data/repositories/entries_repository.dart';

class EntriesController extends StateNotifier<AsyncValue<List<EntryModel>>> {
  EntriesController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final EntriesRepository _repo;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(EntryModel entry) async {
    await _repo.upsert(entry);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> bulkDelete(List<String> ids) async {
    await _repo.bulkDelete(ids);
    await load();
  }
}

