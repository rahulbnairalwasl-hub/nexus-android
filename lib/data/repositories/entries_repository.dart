import 'package:hive/hive.dart';

import '../../core/extensions/string_extensions.dart';
import '../database/hive_boxes.dart';
import '../models/entry_model.dart';

class EntriesRepository {
  EntriesRepository(this._entriesBox);

  final Box<dynamic> _entriesBox;

  factory EntriesRepository.hive() => EntriesRepository(Hive.box<dynamic>(HiveBoxes.entries));

  List<EntryModel> getAll() {
    final items = _entriesBox.values
        .whereType<Map>()
        .map((e) => EntryModel.fromJson(Map<dynamic, dynamic>.from(e)))
        .toList();
    items.sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(1970)).compareTo(a.updatedAt ?? a.createdAt ?? DateTime(1970)));
    return items;
  }

  EntryModel? getById(String id) {
    final raw = _entriesBox.get(id);
    if (raw is! Map) return null;
    return EntryModel.fromJson(Map<dynamic, dynamic>.from(raw));
  }

  List<EntryModel> bySection(String sectionId) {
    return getAll().where((e) => e.sectionId == sectionId).toList();
  }

  List<EntryModel> highlighted() {
    return getAll().where((e) => e.isHighlightActive).toList();
  }

  List<EntryModel> withEventDates() {
    return getAll().where((e) => e.eventDateTime != null).toList();
  }

  List<EntryModel> search(String query, {String? sectionId}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return <EntryModel>[];
    return getAll()
        .where((e) => sectionId == null ? true : e.sectionId == sectionId)
        .where((e) => e.searchText.fuzzyContains(q))
        .toList();
  }

  Future<void> upsert(EntryModel entry) async {
    final now = DateTime.now();
    final updated = entry.copyWith(
      updatedAt: now,
      createdAt: entry.createdAt ?? now,
      lastContactDate: entry.lastContactDate ?? now,
    );
    await _entriesBox.put(updated.id, updated.toJson());
  }

  Future<void> delete(String id) async {
    await _entriesBox.delete(id);
  }

  Future<void> bulkDelete(List<String> ids) async {
    await _entriesBox.deleteAll(ids);
  }

  List<EntryModel> possibleDuplicates({
    required String sectionId,
    required Map<String, dynamic> values,
    List<String> keys = const <String>[],
  }) {
    final candidates = bySection(sectionId);
    if (candidates.isEmpty) return <EntryModel>[];

    final normalized = values.map((k, v) => MapEntry(k, v.toString().toLowerCase().trim()));

    return candidates.where((e) {
      final v = e.values.map((k, v) => MapEntry(k, v.toString().toLowerCase().trim()));
      for (final key in keys) {
        final a = normalized[key];
        final b = v[key];
        if (a != null && a.isNotEmpty && b != null && b.isNotEmpty && a == b) return true;
      }
      return false;
    }).toList();
  }
}

