class AchievementModel {
  const AchievementModel({
    required this.id,
    required this.title,
    required this.description,
    this.unlockedAt,
  });

  final String id;
  final String title;
  final String description;
  final DateTime? unlockedAt;

  bool get unlocked => unlockedAt != null;

  AchievementModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? unlockedAt,
  }) {
    return AchievementModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'description': description,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory AchievementModel.fromJson(Map<dynamic, dynamic> json) {
    return AchievementModel(
      id: (json['id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      unlockedAt: DateTime.tryParse((json['unlockedAt'] ?? '').toString()),
    );
  }
}
