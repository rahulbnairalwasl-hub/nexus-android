import '../../data/models/section_field.dart';
import '../../data/models/section_model.dart';

class ProfessionTemplates {
  const ProfessionTemplates._();

  static List<SectionModel> byProfession(String profession) {
    switch (profession.toLowerCase()) {
      case 'salesperson':
        return _salesTemplates();
      case 'field agent':
        return _fieldAgentTemplates();
      case 'consultant':
        return _consultantTemplates();
      default:
        return _customTemplates();
    }
  }

  static List<SectionModel> _salesTemplates() {
    return <SectionModel>[
      SectionModel(
        name: 'New Leads',
        emoji: 'target',
        description: 'Track potential customers and qualification notes.',
        colorHex: '#00F5FF',
        fields: <SectionField>[
          SectionField(label: 'Customer Name', type: FieldType.textShort, isRequired: true, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Phone', type: FieldType.phone, showInCardPreview: true),
          SectionField(label: 'Email', type: FieldType.email, showInCardPreview: true),
          SectionField(label: 'Company', type: FieldType.textShort, showInCardPreview: true),
          SectionField(label: 'Lead Source', type: FieldType.tags),
          SectionField(label: 'Deal Value', type: FieldType.currency),
          SectionField(label: 'Meeting Date', type: FieldType.dateTime),
          SectionField(label: 'Pipeline Stage', type: FieldType.textShort),
        ],
        pipelineEnabled: true,
        pipelineStages: const <String>['Cold Lead', 'Contacted', 'Meeting Set', 'Proposal Sent', 'Closed'],
      ),
      SectionModel(
        name: 'VIP Accounts',
        emoji: 'diamond',
        description: 'High-value relationships and strategic follow-ups.',
        colorHex: '#FFB800',
        fields: <SectionField>[
          SectionField(label: 'Client Name', type: FieldType.textShort, isRequired: true, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Priority', type: FieldType.rating, showInCardPreview: true),
          SectionField(label: 'Next Action', type: FieldType.textLong, showInCardPreview: true),
          SectionField(label: 'Last Contact', type: FieldType.date),
          SectionField(label: 'Relationship Notes', type: FieldType.textLong),
        ],
      ),
    ];
  }

  static List<SectionModel> _fieldAgentTemplates() {
    return <SectionModel>[
      SectionModel(
        name: 'Site Visits',
        emoji: 'location',
        description: 'On-ground visit records and outcomes.',
        colorHex: '#8B5CF6',
        fields: <SectionField>[
          SectionField(label: 'Location Name', type: FieldType.textShort, isRequired: true, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Contact Person', type: FieldType.textShort, showInCardPreview: true),
          SectionField(label: 'Visit Date', type: FieldType.dateTime, showInCardPreview: true),
          SectionField(label: 'Outcome', type: FieldType.textLong, showInCardPreview: true),
          SectionField(label: 'Geo Tag', type: FieldType.location),
        ],
      ),
      SectionModel(
        name: 'Incidents',
        emoji: 'alert',
        description: 'Track issues, urgency, and status.',
        colorHex: '#FF4F6B',
        fields: <SectionField>[
          SectionField(label: 'Incident Title', type: FieldType.textShort, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Severity', type: FieldType.tags, showInCardPreview: true),
          SectionField(label: 'Reported At', type: FieldType.dateTime, showInCardPreview: true),
          SectionField(label: 'Resolved', type: FieldType.checkbox, showInCardPreview: true),
          SectionField(label: 'Details', type: FieldType.textLong),
        ],
      ),
    ];
  }

  static List<SectionModel> _consultantTemplates() {
    return <SectionModel>[
      SectionModel(
        name: 'Clients',
        emoji: 'briefcase',
        description: 'Consulting clients and engagement notes.',
        colorHex: '#00F5FF',
        fields: <SectionField>[
          SectionField(label: 'Client', type: FieldType.textShort, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Industry', type: FieldType.tags, showInCardPreview: true),
          SectionField(label: 'Engagement Stage', type: FieldType.textShort, showInCardPreview: true),
          SectionField(label: 'Next Milestone', type: FieldType.dateTime, showInCardPreview: true),
          SectionField(label: 'Scope Notes', type: FieldType.textLong),
        ],
      ),
      SectionModel(
        name: 'Action Items',
        emoji: 'check',
        description: 'Execution tasks and deadlines.',
        colorHex: '#8B5CF6',
        fields: <SectionField>[
          SectionField(label: 'Task', type: FieldType.textShort, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Owner', type: FieldType.textShort, showInCardPreview: true),
          SectionField(label: 'Due Date', type: FieldType.date, showInCardPreview: true),
          SectionField(label: 'Progress', type: FieldType.progress, showInCardPreview: true),
          SectionField(label: 'Details', type: FieldType.textLong),
        ],
      ),
    ];
  }

  static List<SectionModel> _customTemplates() {
    return <SectionModel>[
      SectionModel(
        name: 'General Notes',
        emoji: 'note',
        description: 'A flexible workspace to define your own flow.',
        colorHex: '#00F5FF',
        fields: <SectionField>[
          SectionField(label: 'Title', type: FieldType.textShort, isPrimary: true, showInCardPreview: true),
          SectionField(label: 'Description', type: FieldType.textLong, showInCardPreview: true),
          SectionField(label: 'Event Date', type: FieldType.dateTime),
          SectionField(label: 'Tags', type: FieldType.tags),
        ],
      ),
    ];
  }
}
