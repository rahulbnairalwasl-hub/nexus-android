class MoodLogModel {
  const MoodLogModel({
    required this.dateKey,
    required this.energy,
    required this.mood,
  });

  final String dateKey;
  final int energy;
  final String mood;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'dateKey': dateKey,
      'energy': energy,
      'mood': mood,
    };
  }

  factory MoodLogModel.fromJson(Map<dynamic, dynamic> json) {
    return MoodLogModel(
      dateKey: (json['dateKey'] ?? '') as String,
      energy: (json['energy'] ?? 3) as int,
      mood: (json['mood'] ?? 'focused') as String,
    );
  }
}
