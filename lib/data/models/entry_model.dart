import 'dart:ui';

import 'package:uuid/uuid.dart';

enum PriorityLevel { normal, important, vip }
enum HighlightType { star, hot, vip, urgent, priority }

class EntryAttachment {
  EntryAttachment({
    String? id,
    required this.type,
    required this.path,
    this.thumbnailPath,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String type;
  final String path;
  final String? thumbnailPath;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type,
      'path': path,
      'thumbnailPath': thumbnailPath,
    };
  }

  factory EntryAttachment.fromJson(Map<dynamic, dynamic> json) {
    return EntryAttachment(
      id: json['id'] as String?,
      type: (json['type'] ?? 'file') as String,
      path: (json['path'] ?? '') as String,
      thumbnailPath: json['thumbnailPath'] as String?,
    );
  }
}

class GeoTag {
  const GeoTag({required this.latitude, required this.longitude, this.address = ''});

  final double latitude;
  final double longitude;
  final String address;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
    };
  }

  factory GeoTag.fromJson(Map<dynamic, dynamic> json) {
    return GeoTag(
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      address: (json['address'] ?? '') as String,
    );
  }
}

class EntryModel {
  EntryModel({
    String? id,
    required this.sectionId,
    required this.values,
    this.createdAt,
    this.updatedAt,
    this.eventDateTime,
    this.lastContactDate,
    this.priority = PriorityLevel.normal,
    this.highlighted = false,
    this.highlightType,
    this.highlightNote,
    this.highlightExpiry,
    this.tags = const <String>[],
    this.reminderId,
    this.attachments = const <EntryAttachment>[],
    this.quickNotes = '',
    this.canvasMode = false,
    this.geoTag,
    this.relationshipHealthScore,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String sectionId;
  final Map<String, dynamic> values;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? eventDateTime;
  final DateTime? lastContactDate;
  final PriorityLevel priority;
  final bool highlighted;
  final HighlightType? highlightType;
  final String? highlightNote;
  final DateTime? highlightExpiry;
  final List<String> tags;
  final String? reminderId;
  final List<EntryAttachment> attachments;
  final String quickNotes;
  final bool canvasMode;
  final GeoTag? geoTag;
  final int? relationshipHealthScore;

  EntryModel copyWith({
    String? id,
    String? sectionId,
    Map<String, dynamic>? values,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? eventDateTime,
    DateTime? lastContactDate,
    PriorityLevel? priority,
    bool? highlighted,
    HighlightType? highlightType,
    bool clearHighlightType = false,
    String? highlightNote,
    bool clearHighlightNote = false,
    DateTime? highlightExpiry,
    bool clearHighlightExpiry = false,
    List<String>? tags,
    String? reminderId,
    bool clearReminderId = false,
    List<EntryAttachment>? attachments,
    String? quickNotes,
    bool? canvasMode,
    GeoTag? geoTag,
    bool clearGeoTag = false,
    int? relationshipHealthScore,
  }) {
    return EntryModel(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      values: values ?? this.values,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      eventDateTime: eventDateTime ?? this.eventDateTime,
      lastContactDate: lastContactDate ?? this.lastContactDate,
      priority: priority ?? this.priority,
      highlighted: highlighted ?? this.highlighted,
      highlightType: clearHighlightType ? null : highlightType ?? this.highlightType,
      highlightNote: clearHighlightNote ? null : highlightNote ?? this.highlightNote,
      highlightExpiry: clearHighlightExpiry ? null : highlightExpiry ?? this.highlightExpiry,
      tags: tags ?? this.tags,
      reminderId: clearReminderId ? null : reminderId ?? this.reminderId,
      attachments: attachments ?? this.attachments,
      quickNotes: quickNotes ?? this.quickNotes,
      canvasMode: canvasMode ?? this.canvasMode,
      geoTag: clearGeoTag ? null : geoTag ?? this.geoTag,
      relationshipHealthScore: relationshipHealthScore ?? this.relationshipHealthScore,
    );
  }

  Color get highlightColor {
    switch (highlightType) {
      case HighlightType.hot:
        return const Color(0xFFFF4F6B);
      case HighlightType.vip:
        return const Color(0xFFFFB800);
      case HighlightType.urgent:
        return const Color(0xFFF43F5E);
      case HighlightType.priority:
        return const Color(0xFF8B5CF6);
      case HighlightType.star:
      default:
        return const Color(0xFF00F5FF);
    }
  }

  bool get isHighlightActive {
    if (!highlighted) return false;
    if (highlightExpiry == null) return true;
    return highlightExpiry!.isAfter(DateTime.now());
  }

  String get searchText {
    final valueText = values.values.map((e) => e.toString()).join(' ');
    return '$valueText $quickNotes ${tags.join(' ')}'.toLowerCase();
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'sectionId': sectionId,
      'values': values,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
      'eventDateTime': eventDateTime?.toIso8601String(),
      'lastContactDate': lastContactDate?.toIso8601String(),
      'priority': priority.name,
      'highlighted': highlighted,
      'highlightType': highlightType?.name,
      'highlightNote': highlightNote,
      'highlightExpiry': highlightExpiry?.toIso8601String(),
      'tags': tags,
      'reminderId': reminderId,
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'quickNotes': quickNotes,
      'canvasMode': canvasMode,
      'geoTag': geoTag?.toJson(),
      'relationshipHealthScore': relationshipHealthScore,
    };
  }

  factory EntryModel.fromJson(Map<dynamic, dynamic> json) {
    final attachmentsJson = (json['attachments'] as List?) ?? <dynamic>[];

    return EntryModel(
      id: json['id'] as String?,
      sectionId: (json['sectionId'] ?? '') as String,
      values: Map<String, dynamic>.from((json['values'] as Map?) ?? <dynamic, dynamic>{}),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
      eventDateTime: DateTime.tryParse((json['eventDateTime'] ?? '').toString()),
      lastContactDate: DateTime.tryParse((json['lastContactDate'] ?? '').toString()),
      priority: PriorityLevel.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => PriorityLevel.normal,
      ),
      highlighted: (json['highlighted'] ?? false) as bool,
      highlightType: json['highlightType'] == null
          ? null
          : HighlightType.values.firstWhere(
              (e) => e.name == json['highlightType'],
              orElse: () => HighlightType.star,
            ),
      highlightNote: json['highlightNote'] as String?,
      highlightExpiry: DateTime.tryParse((json['highlightExpiry'] ?? '').toString()),
      tags: ((json['tags'] as List?) ?? <dynamic>[]).map((e) => e.toString()).toList(),
      reminderId: json['reminderId'] as String?,
      attachments: attachmentsJson
          .map((e) => EntryAttachment.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      quickNotes: (json['quickNotes'] ?? '') as String,
      canvasMode: (json['canvasMode'] ?? false) as bool,
      geoTag: json['geoTag'] == null
          ? null
          : GeoTag.fromJson(Map<String, dynamic>.from(json['geoTag'] as Map)),
      relationshipHealthScore: json['relationshipHealthScore'] as int?,
    );
  }
}
