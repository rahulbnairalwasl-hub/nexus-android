import 'package:hive/hive.dart';

import '../database/hive_boxes.dart';
import '../models/tag_model.dart';

class TagsRepository {
  TagsRepository(this._tagsBox);

  final Box<dynamic> _tagsBox;

  factory TagsRepository.hive() => TagsRepository(Hive.box<dynamic>(HiveBoxes.tags));

  List<TagModel> getAll() {
    final items = _tagsBox.values.whereType<Map>().map((e) => TagModel.fromJson(Map<dynamic, dynamic>.from(e))).toList();
    items.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return items;
  }

  Future<void> upsert(TagModel tag) async {
    await _tagsBox.put(tag.id, tag.toJson());
  }

  Future<void> delete(String id) async {
    await _tagsBox.delete(id);
  }
}

