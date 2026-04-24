import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

enum FieldType {
  textShort,
  textLong,
  number,
  phone,
  email,
  date,
  dateTime,
  checkbox,
  tags,
  rating,
  image,
  voice,
  url,
  currency,
  location,
  color,
  progress,
}

class SectionField {
  SectionField({
    String? id,
    required this.label,
    required this.type,
    this.placeholder = '',
    this.isRequired = false,
    this.showInCardPreview = false,
    this.isPrimary = false,
    this.order = 0,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String label;
  final FieldType type;
  final String placeholder;
  final bool isRequired;
  final bool showInCardPreview;
  final bool isPrimary;
  final int order;

  SectionField copyWith({
    String? id,
    String? label,
    FieldType? type,
    String? placeholder,
    bool? isRequired,
    bool? showInCardPreview,
    bool? isPrimary,
    int? order,
  }) {
    return SectionField(
      id: id ?? this.id,
      label: label ?? this.label,
      type: type ?? this.type,
      placeholder: placeholder ?? this.placeholder,
      isRequired: isRequired ?? this.isRequired,
      showInCardPreview: showInCardPreview ?? this.showInCardPreview,
      isPrimary: isPrimary ?? this.isPrimary,
      order: order ?? this.order,
    );
  }

  String get typeLabel {
    switch (type) {
      case FieldType.textShort:
        return 'Text';
      case FieldType.textLong:
        return 'Long Text';
      case FieldType.number:
        return 'Number';
      case FieldType.phone:
        return 'Phone';
      case FieldType.email:
        return 'Email';
      case FieldType.date:
        return 'Date';
      case FieldType.dateTime:
        return 'Date Time';
      case FieldType.checkbox:
        return 'Checkbox';
      case FieldType.tags:
        return 'Tags';
      case FieldType.rating:
        return 'Rating';
      case FieldType.image:
        return 'Image';
      case FieldType.voice:
        return 'Voice';
      case FieldType.url:
        return 'Link';
      case FieldType.currency:
        return 'Currency';
      case FieldType.location:
        return 'Location';
      case FieldType.color:
        return 'Color';
      case FieldType.progress:
        return 'Progress';
    }
  }

  dynamic defaultValue() {
    switch (type) {
      case FieldType.checkbox:
        return false;
      case FieldType.rating:
        return 0;
      case FieldType.tags:
        return <String>[];
      case FieldType.progress:
        return 0;
      case FieldType.color:
        return Colors.transparent.toARGB32();
      default:
        return null;
    }
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'type': type.name,
      'placeholder': placeholder,
      'isRequired': isRequired,
      'showInCardPreview': showInCardPreview,
      'isPrimary': isPrimary,
      'order': order,
    };
  }

  factory SectionField.fromJson(Map<String, dynamic> json) {
    return SectionField(
      id: json['id'] as String?,
      label: (json['label'] ?? '') as String,
      type: FieldType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => FieldType.textShort,
      ),
      placeholder: (json['placeholder'] ?? '') as String,
      isRequired: (json['isRequired'] ?? false) as bool,
      showInCardPreview: (json['showInCardPreview'] ?? false) as bool,
      isPrimary: (json['isPrimary'] ?? false) as bool,
      order: (json['order'] ?? 0) as int,
    );
  }
}
