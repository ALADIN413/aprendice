import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

class PdfExportService {
  Future<File> generateProgressCertificate({
    required DeviceProfile profile,
    required List<ProgressRecord> progressRecords,
  }) async {
    final pdf = pw.Document();

    final totalSessions = progressRecords.length;
    final avgScore = totalSessions > 0
        ? progressRecords.map((r) => r.score).reduce((a, b) => a + b) /
            totalSessions
        : 0.0;

    final skillTotals = <String, List<int>>{};
    for (final r in progressRecords) {
      skillTotals.putIfAbsent(r.skillType.name, () => []).add(r.score);
    }

    final skillAverages = <String, double>{};
    for (final entry in skillTotals.entries) {
      skillAverages[entry.key] =
          entry.value.reduce((a, b) => a + b) / entry.value.length;
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Aprendice',
              style: const pw.TextStyle(
                fontSize: 32,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo700,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Learning Progress Certificate',
            style: const pw.TextStyle(
              fontSize: 20,
              color: PdfColors.grey700,
            ),
          ),
          pw.Divider(color: PdfColors.indigo200),
          pw.SizedBox(height: 16),
          pw.Text(
            'This certifies that the learner has completed the following progress.',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Learner Profile',
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo700,
            ),
          ),
          pw.SizedBox(height: 8),
          _buildInfoRow('Target Language', profile.targetLanguage.toUpperCase()),
          _buildInfoRow('Native Language', profile.nativeLanguage.toUpperCase()),
          _buildInfoRow('Goal', profile.motivationTag.name.toUpperCase()),
          _buildInfoRow('Enrolled', DateFormat('MMM d, yyyy').format(profile.createdAt)),
          pw.SizedBox(height: 24),
          pw.Text(
            'Overall Statistics',
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo700,
            ),
          ),
          pw.SizedBox(height: 8),
          _buildInfoRow('Total Practice Sessions', '$totalSessions'),
          _buildInfoRow('Average Score', '${avgScore.toStringAsFixed(1)}%'),
          pw.SizedBox(height: 24),
          pw.Text(
            'Skill Breakdown',
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo700,
            ),
          ),
          pw.SizedBox(height: 8),
          if (skillAverages.isEmpty)
            pw.Text('No skill data recorded yet.',
                style: const pw.TextStyle(color: PdfColors.grey600))
          else
            ...skillAverages.entries.map(
              (e) => _buildInfoRow(
                '${e.key[0].toUpperCase()}${e.key.substring(1)}',
                '${e.value.toStringAsFixed(1)}%',
              ),
            ),
          pw.SizedBox(height: 16),
          _buildSkillBars(skillAverages),
          pw.SizedBox(height: 40),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 8),
          pw.Text(
            'Generated on ${DateFormat('MMMM d, yyyy').format(DateTime.now())} by Aprendice',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey500,
            ),
          ),
          pw.Text(
            'This certificate is generated locally on your device.',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey500,
            ),
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/aprendice_progress_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 12)),
          pw.Text(value,
              style: const pw.TextStyle(
                  fontSize: 12, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  pw.Widget _buildSkillBars(Map<String, double> skills) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: skills.entries.map((e) {
        final pct = (e.value / 100).clamp(0.0, 1.0);
        return pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 80,
                child: pw.Text(
                  '${e.key[0].toUpperCase()}${e.key.substring(1)}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
              pw.Expanded(
                child: pw.Container(
                  height: 12,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Align(
                    alignment: pw.Alignment.centerLeft,
                    child: pw.Container(
                      width: pct * 500,
                      height: 12,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.indigo400,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.SizedBox(
                width: 40,
                child: pw.Text(
                  '${e.value.toStringAsFixed(0)}%',
                  style: const pw.TextStyle(fontSize: 11),
                  textAlign: pw.TextAlign.right,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
