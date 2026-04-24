import 'dart:convert';
import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../../core/constants/app_secrets.dart';
import '../../data/models/section_field.dart';

class AiAction {
  const AiAction({required this.type, this.title, this.payload});

  final String type;
  final String? title;
  final Map<String, dynamic>? payload;

  factory AiAction.fromJson(Map<String, dynamic> json) {
    return AiAction(
      type: (json['type'] ?? '').toString(),
      title: json['title']?.toString(),
      payload: json['payload'] is Map ? Map<String, dynamic>.from(json['payload'] as Map) : null,
    );
  }
}

class AiStructuredResponse {
  const AiStructuredResponse({required this.answer, this.actions = const <AiAction>[]});

  final String answer;
  final List<AiAction> actions;
}

class BusinessCardExtract {
  const BusinessCardExtract({
    this.name,
    this.phone,
    this.email,
    this.company,
    this.title,
  });

  final String? name;
  final String? phone;
  final String? email;
  final String? company;
  final String? title;

  factory BusinessCardExtract.fromJson(Map<String, dynamic> json) {
    return BusinessCardExtract(
      name: json['name']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      company: json['company']?.toString(),
      title: json['title']?.toString(),
    );
  }
}

class GeminiService {
  GeminiService._();

  static final GeminiService instance = GeminiService._();

  bool get available => AppSecrets.geminiApiKey.trim().isNotEmpty;

  GenerativeModel _model({String model = 'gemini-1.5-flash'}) {
    return GenerativeModel(model: model, apiKey: AppSecrets.geminiApiKey);
  }

  Future<String> generatePlainText(String prompt, {String? systemHint}) async {
    if (!available) return _fallback(prompt);
    try {
      final model = _model();
      final fullPrompt = (systemHint == null || systemHint.trim().isEmpty) ? prompt : 'SYSTEM:\\n$systemHint\\n\\n$prompt';
      final resp = await model.generateContent(<Content>[Content.text(fullPrompt)]);
      return (resp.text ?? '').trim().isEmpty ? _fallback(prompt) : (resp.text ?? '').trim();
    } catch (_) {
      return _fallback(prompt);
    }
  }

  Future<List<SectionField>> suggestColumns({
    required String sectionName,
    required String description,
  }) async {
    final prompt = '''
You are designing a customizable CRM diary section schema.
Return a JSON array of fields. Each item:
{ "label": "string", "type": "one of: textShort,textLong,number,phone,email,date,dateTime,checkbox,tags,rating,image,voice,url,currency,location,color,progress", "placeholder": "string", "isRequired": bool, "showInCardPreview": bool, "isPrimary": bool }
Rules:
- Provide 6-10 fields.
- Exactly one field must have isPrimary=true.
- Prefer field types that fit the section.

Section name: "$sectionName"
Section description: "$description"
''';

    final raw = await generatePlainText(prompt);
    try {
      final jsonStart = raw.indexOf('[');
      final jsonEnd = raw.lastIndexOf(']');
      if (jsonStart == -1 || jsonEnd == -1) return <SectionField>[];
      final array = jsonDecode(raw.substring(jsonStart, jsonEnd + 1)) as List<dynamic>;
      final fields = array
          .whereType<Map>()
          .map((e) => _fieldFromAi(Map<String, dynamic>.from(e)))
          .toList();
      if (fields.where((f) => f.isPrimary).isEmpty && fields.isNotEmpty) {
        fields[0] = fields[0].copyWith(isPrimary: true);
      }
      return fields;
    } catch (_) {
      return <SectionField>[];
    }
  }

  Future<AiStructuredResponse> queryWithContext({
    required String question,
    required String context,
  }) async {
    final prompt = '''
You are NEXUS MIND, an assistant for an offline-first field diary / personal CRM.
Answer using the provided LOCAL context only. If the context is insufficient, ask a short clarifying question.
Return STRICT JSON:
{ "answer": "string", "actions": [ { "type": "open_entry|set_reminder|mark_vip|none", "title": "string", "payload": { } } ] }

LOCAL CONTEXT:
$context

USER QUESTION:
$question
''';

    final raw = await generatePlainText(prompt);
    try {
      final objStart = raw.indexOf('{');
      final objEnd = raw.lastIndexOf('}');
      if (objStart == -1 || objEnd == -1) {
        return AiStructuredResponse(answer: raw.trim().isEmpty ? _fallback(question) : raw);
      }
      final obj = jsonDecode(raw.substring(objStart, objEnd + 1)) as Map<String, dynamic>;
      final actions = (obj['actions'] as List?)
              ?.whereType<Map>()
              .map((e) => AiAction.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          <AiAction>[];
      return AiStructuredResponse(answer: (obj['answer'] ?? '').toString(), actions: actions);
    } catch (_) {
      return AiStructuredResponse(answer: raw.trim().isEmpty ? _fallback(question) : raw);
    }
  }

  Future<BusinessCardExtract?> extractBusinessCard(Uint8List bytes, {String mimeType = 'image/jpeg'}) async {
    if (!available) return null;
    try {
      final model = _model();
      final prompt = '''
Extract business card details.
Return STRICT JSON:
{ "name": "", "phone": "", "email": "", "company": "", "title": "" }
If a field is missing, return empty string.
''';

      final resp = await model.generateContent(<Content>[
        Content.multi(<Part>[TextPart(prompt), DataPart(mimeType, bytes)]),
      ]);

      final raw = (resp.text ?? '').trim();
      final objStart = raw.indexOf('{');
      final objEnd = raw.lastIndexOf('}');
      if (objStart == -1 || objEnd == -1) return null;
      final obj = jsonDecode(raw.substring(objStart, objEnd + 1)) as Map<String, dynamic>;
      return BusinessCardExtract.fromJson(obj);
    } catch (_) {
      return null;
    }
  }

  SectionField _fieldFromAi(Map<String, dynamic> json) {
    final typeRaw = (json['type'] ?? 'textShort').toString();
    final type = FieldType.values.firstWhere(
      (e) => e.name.toLowerCase() == typeRaw.toLowerCase(),
      orElse: () => FieldType.textShort,
    );
    return SectionField(
      label: (json['label'] ?? '').toString(),
      type: type,
      placeholder: (json['placeholder'] ?? '').toString(),
      isRequired: (json['isRequired'] ?? false) == true,
      showInCardPreview: (json['showInCardPreview'] ?? false) == true,
      isPrimary: (json['isPrimary'] ?? false) == true,
    );
  }

  String _fallback(String prompt) {
    final q = prompt.toLowerCase();
    if (q.contains('briefing') || q.contains('today')) {
      return 'Today: focus on your highest-priority follow-ups, clear overdue reminders, and add one meaningful note to your most important relationship.';
    }
    if (q.contains('vip')) {
      return 'Try filtering your Highlights for VIP and sorting by last contact date. Anyone untouched for 7+ days should get a follow-up reminder.';
    }
    return 'I can help, but AI is unavailable right now. Add more detail, or enable Gemini by setting `--dart-define=GEMINI_API_KEY=...`.';
  }
}
