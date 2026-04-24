import 'package:uuid/uuid.dart';

enum ReminderType { single, recurring, countdown }

enum ReminderStatus { upcoming, overdue, completed }

class ReminderModel {
  ReminderModel({
    String? id,
    required this.entryId,
    required this.sectionId,
    required this.scheduledAt,
    required this.message,
    this.type = ReminderType.single,
    this.completed = false,
    this.createdAt,
    this.notificationId,
    this.recurrenceRule,
    this.countdownOffsetDays,
    this.lastTriggeredAt,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String entryId;
  final String sectionId;
  final DateTime scheduledAt;
  final String message;
  final ReminderType type;
  final bool completed;
  final DateTime? createdAt;
  final int? notificationId;
  final String? recurrenceRule;
  final int? countdownOffsetDays;
  final DateTime? lastTriggeredAt;

  ReminderStatus get status {
    if (completed) return ReminderStatus.completed;
    if (scheduledAt.isBefore(DateTime.now())) return ReminderStatus.overdue;
    return ReminderStatus.upcoming;
  }

  ReminderModel copyWith({
    String? id,
    String? entryId,
    String? sectionId,
    DateTime? scheduledAt,
    String? message,
    ReminderType? type,
    bool? completed,
    DateTime? createdAt,
    int? notificationId,
    String? recurrenceRule,
    int? countdownOffsetDays,
    DateTime? lastTriggeredAt,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      sectionId: sectionId ?? this.sectionId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      message: message ?? this.message,
      type: type ?? this.type,
      completed: completed ?? this.completed,
      createdAt: createdAt ?? this.createdAt,
      notificationId: notificationId ?? this.notificationId,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      countdownOffsetDays: countdownOffsetDays ?? this.countdownOffsetDays,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'entryId': entryId,
      'sectionId': sectionId,
      'scheduledAt': scheduledAt.toIso8601String(),
      'message': message,
      'type': type.name,
      'completed': completed,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'notificationId': notificationId,
      'recurrenceRule': recurrenceRule,
      'countdownOffsetDays': countdownOffsetDays,
      'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
    };
  }

  factory ReminderModel.fromJson(Map<dynamic, dynamic> json) {
    return ReminderModel(
      id: json['id'] as String?,
      entryId: (json['entryId'] ?? '') as String,
      sectionId: (json['sectionId'] ?? '') as String,
      scheduledAt: DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ?? DateTime.now(),
      message: (json['message'] ?? '') as String,
      type: ReminderType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ReminderType.single,
      ),
      completed: (json['completed'] ?? false) as bool,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      notificationId: json['notificationId'] as int?,
      recurrenceRule: json['recurrenceRule'] as String?,
      countdownOffsetDays: json['countdownOffsetDays'] as int?,
      lastTriggeredAt: DateTime.tryParse((json['lastTriggeredAt'] ?? '').toString()),
    );
  }
}
