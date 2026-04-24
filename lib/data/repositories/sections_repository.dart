import 'package:hive/hive.dart';

import '../../core/constants/profession_templates.dart';
import '../database/hive_boxes.dart';
import '../models/section_model.dart';

class SectionsRepository {
  SectionsRepository(this._sectionsBox);

  final Box<dynamic> _sectionsBox;

  factory SectionsRepository.hive() => SectionsRepository(Hive.box<dynamic>(HiveBoxes.sections));

  List<SectionModel> getAll({bool includeArchived = false}) {
    final items = _sectionsBox.values
        .whereType<Map>()
        .map((e) => SectionModel.fromJson(Map<dynamic, dynamic>.from(e)))
        .where((s) => includeArchived ? true : !s.archived)
        .toList();

    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return items;
  }

  SectionModel? getById(String id) {
    final raw = _sectionsBox.get(id);
    if (raw is! Map) return null;
    return SectionModel.fromJson(Map<dynamic, dynamic>.from(raw));
  }

  Future<void> upsert(SectionModel section) async {
    final now = DateTime.now();
    final updated = section.copyWith(
      updatedAt: now,
      createdAt: section.createdAt ?? now,
    );
    await _sectionsBox.put(updated.id, updated.toJson());
  }

  Future<void> archive(String id, bool archived) async {
    final existing = getById(id);
    if (existing == null) return;
    await upsert(existing.copyWith(archived: archived));
  }

  Future<void> delete(String id) async {
    await _sectionsBox.delete(id);
  }

  Future<void> reorder(List<SectionModel> ordered) async {
    for (var i = 0; i < ordered.length; i++) {
      await upsert(ordered[i].copyWith(sortOrder: i));
    }
  }

  Future<void> seedProfessionTemplatesIfEmpty(String profession) async {
    if (_sectionsBox.isNotEmpty) return;
    final templates = ProfessionTemplates.byProfession(profession);
    for (var i = 0; i < templates.length; i++) {
      await upsert(templates[i].copyWith(sortOrder: i));
    }
  }
}

