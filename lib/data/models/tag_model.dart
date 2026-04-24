import 'dart:ui';

import 'package:uuid/uuid.dart';

class TagModel {
  TagModel({String? id, required this.label, required this.colorHex}) : id = id ?? const Uuid().v4();

  final String id;
  final String label;
  final String colorHex;

  Color get color {
    final hex = colorHex.replaceAll('#', '');
    return Color(int.tryParse('FF$hex', radix: 16) ?? 0xFF00F5FF);
  }

  TagModel copyWith({String? id, String? label, String? colorHex}) {
    return TagModel(
      id: id ?? this.id,
      label: label ?? this.label,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'colorHex': colorHex,
    };
  }

  factory TagModel.fromJson(Map<dynamic, dynamic> json) {
    return TagModel(
      id: json['id'] as String?,
      label: (json['label'] ?? '') as String,
      colorHex: (json['colorHex'] ?? '#00F5FF') as String,
    );
  }
}
