import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// One section of a report: a heading and its lines.
typedef ReportSection = ({String heading, List<String> lines});

/// Gateway to making and sharing a PDF report (pdf, printing): the text is
/// prepared by the app; this only lays it out on A4 and hands it to the
/// phone's share sheet (WhatsApp, email, print).
class ReportPdfExternal {
  const ReportPdfExternal();

  /// The PDF for [title], [subtitle] and [sections].
  Future<Uint8List> build({
    required String title,
    required String subtitle,
    required List<ReportSection> sections,
    required String footer,
  }) {
    final doc = pw.Document(title: title);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (context) => pw.Text(
          footer,
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            subtitle,
            style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800),
          ),
          pw.SizedBox(height: 16),
          for (final section in sections) ...[
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.blueGrey300),
                ),
              ),
              child: pw.Text(
                section.heading,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
            ),
            pw.SizedBox(height: 6),
            for (final line in section.lines)
              pw.Bullet(text: line, style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 12),
          ],
        ],
      ),
    );
    return doc.save();
  }

  /// Opens the share sheet with the PDF as [fileName].
  Future<bool> share(Uint8List bytes, String fileName) =>
      Printing.sharePdf(bytes: bytes, filename: fileName);
}
