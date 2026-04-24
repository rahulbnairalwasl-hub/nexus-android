import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';

class ExportService {
  ExportService._();

  static final ExportService instance = ExportService._();

  Future<File> exportSectionToCsv({
    required SectionModel section,
    required List<EntryModel> entries,
  }) async {
    final headers = <String>[
      'id',
      'createdAt',
      'updatedAt',
      'eventDateTime',
      ...section.fields.map((f) => f.label),
      'tags',
      'quickNotes',
    ];

    final rows = <List<String>>[headers];
    for (final e in entries) {
      final values = section.fields.map((f) => (e.values[f.id] ?? '').toString()).toList();
      rows.add(<String>[
        e.id,
        (e.createdAt ?? DateTime(1970)).toIso8601String(),
        (e.updatedAt ?? DateTime(1970)).toIso8601String(),
        e.eventDateTime?.toIso8601String() ?? '',
        ...values,
        e.tags.join('|'),
        e.quickNotes,
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${section.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.csv');
    return file.writeAsString(csv);
  }

  Future<File> exportSectionToPdf({
    required SectionModel section,
    required List<EntryModel> entries,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => <pw.Widget>[
          pw.Text(section.name, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('Exported: ${DateHelper.friendlyDateTime(DateTime.now())}'),
          pw.SizedBox(height: 16),
          for (final e in entries) ...<pw.Widget>[
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(border: pw.Border.all(width: 1)),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text('Entry ${e.id}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 6),
                  for (final f in section.fields)
                    pw.Text('${f.label}: ${(e.values[f.id] ?? '').toString()}'),
                  if (e.quickNotes.trim().isNotEmpty) pw.SizedBox(height: 6),
                  if (e.quickNotes.trim().isNotEmpty) pw.Text('Notes: ${e.quickNotes}'),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
          ],
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${section.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf');
    return file.writeAsBytes(await doc.save());
  }

  Future<void> shareFile(File file, {String? subject}) async {
    await Share.shareXFiles(<XFile>[XFile(file.path)], subject: subject);
  }

  Future<void> shareText(String text, {String? subject}) async {
    await Share.share(text, subject: subject);
  }
}
