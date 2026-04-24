import 'dart:ui';

import 'package:uuid/uuid.dart';

import 'section_field.dart';

class SectionModel {
  SectionModel({
    String? id,
    required this.name,
    this.emoji = 'folder',
    this.description = '',
    this.colorHex = '#00F5FF',
    this.fields = const <SectionField>[],
    this.createdAt,
    this.updatedAt,
    this.archived = false,
    this.sortOrder = 0,
    this.pipelineEnabled = false,
    this.pipelineStages = const <String>[],
    this.savedAsTemplate = false,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String name;
  final String emoji;
  final String description;
  final String colorHex;
  final List<SectionField> fields;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool archived;
  final int sortOrder;
  final bool pipelineEnabled;
  final List<String> pipelineStages;
  final bool savedAsTemplate;

  SectionModel copyWith({
    String? id,
    String? name,
    String? emoji,
    String? description,
    String? colorHex,
    List<SectionField>? fields,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? archived,
    int? sortOrder,
    bool? pipelineEnabled,
    List<String>? pipelineStages,
    bool? savedAsTemplate,
  }) {
    return SectionModel(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      description: description ?? this.description,
      colorHex: colorHex ?? this.colorHex,
      fields: fields ?? this.fields,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      pipelineEnabled: pipelineEnabled ?? this.pipelineEnabled,
      pipelineStages: pipelineStages ?? this.pipelineStages,
      savedAsTemplate: savedAsTemplate ?? this.savedAsTemplate,
    );
  }

  Color get color {
    final value = colorHex.replaceAll('#', '');
    final argb = int.tryParse('FF$value', radix: 16) ?? 0xFF00F5FF;
    return Color(argb);
  }

  SectionField? get primaryField {
    try {
      return fields.firstWhere((f) => f.isPrimary);
    } catch (_) {
      return fields.isNotEmpty ? fields.first : null;
    }
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'emoji': emoji,
      'description': description,
      'colorHex': colorHex,
      'fields': fields.map((f) => f.toJson()).toList(),
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
      'archived': archived,
      'sortOrder': sortOrder,
      'pipelineEnabled': pipelineEnabled,
      'pipelineStages': pipelineStages,
      'savedAsTemplate': savedAsTemplate,
    };
  }

  factory SectionModel.fromJson(Map<dynamic, dynamic> json) {
    final rawFields = (json['fields'] as List?) ?? <dynamic>[];
    return SectionModel(
      id: json['id'] as String?,
      name: (json['name'] ?? '') as String,
      emoji: (json['emoji'] ?? 'folder') as String,
      description: (json['description'] ?? '') as String,
      colorHex: (json['colorHex'] ?? '#00F5FF') as String,
      fields: rawFields
          .map((e) => SectionField.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
      archived: (json['archived'] ?? false) as bool,
      sortOrder: (json['sortOrder'] ?? 0) as int,
      pipelineEnabled: (json['pipelineEnabled'] ?? false) as bool,
      pipelineStages: ((json['pipelineStages'] as List?) ?? <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      savedAsTemplate: (json['savedAsTemplate'] ?? false) as bool,
    );
  }
}
