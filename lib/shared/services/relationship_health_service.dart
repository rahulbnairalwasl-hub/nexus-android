import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';

class RelationshipHealthService {
  const RelationshipHealthService._();

  static int compute({
    required EntryModel entry,
    required List<ReminderModel> remindersForEntry,
  }) {
    var score = 60;

    final lastContact = entry.lastContactDate ?? entry.updatedAt ?? entry.createdAt ?? DateTime.now();
    final days = DateTime.now().difference(lastContact).inDays;
    score -= (days * 3).clamp(0, 45);

    final total = remindersForEntry.length;
    final completed = remindersForEntry.where((r) => r.completed).length;
    if (total > 0) {
      final rate = (completed / total);
      score += (rate * 20).round();
    }

    if (entry.isHighlightActive) {
      score += 8;
      if (entry.highlightType == HighlightType.vip) score += 8;
    }

    final noteBoost = (entry.quickNotes.trim().length / 80).clamp(0, 10).round();
    score += noteBoost;

    return score.clamp(0, 100);
  }
}

