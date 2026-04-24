enum AiRole { user, assistant }

class AiChatMessage {
  const AiChatMessage({
    required this.role,
    required this.text,
    required this.createdAt,
    this.actions = const <String>[],
    this.relatedEntryId,
  });

  final AiRole role;
  final String text;
  final DateTime createdAt;
  final List<String> actions;
  final String? relatedEntryId;

  AiChatMessage copyWith({
    AiRole? role,
    String? text,
    DateTime? createdAt,
    List<String>? actions,
    String? relatedEntryId,
  }) {
    return AiChatMessage(
      role: role ?? this.role,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      actions: actions ?? this.actions,
      relatedEntryId: relatedEntryId ?? this.relatedEntryId,
    );
  }
}
