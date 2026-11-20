import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// One section of a report: a heading and its lines.
typedef ReportSection = ({String heading, List<String> lines});

/// One set of bars or one line in a [ReportChart]. [colour] is 0xRRGGBB.
class ReportSeries {
  const ReportSeries(this.name, this.colour, this.values);

  final String name;
  final int colour;

  /// One value per label; `null` where nothing was recorded.
  final List<double?> values;
}

/// A chart in a report, described by the app: bars (one slot per label,
/// the series side by side) or lines, between [lo] and [hi], with an
/// optional dashed [guide] line (a goal, or where "high" starts).
class ReportChart {
  const ReportChart({
    required this.title,
    required this.labels,
    required this.series,
    required this.lo,
    required this.hi,
    this.isLine = false,
    this.guide,
    this.guideLabel,
  });

  final String title;

  /// Under each slot; empty to leave a slot unlabelled.
  final List<String> labels;
  final List<ReportSeries> series;
  final double lo;
  final double hi;
  final bool isLine;
  final double? guide;
  final String? guideLabel;
}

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
    String chartsTitle = '',
    List<ReportChart> charts = const [],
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
            _heading(section.heading),
            pw.SizedBox(height: 6),
            for (final line in section.lines)
              pw.Bullet(text: line, style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 12),
          ],
          if (charts.isNotEmpty) ...[
            _heading(chartsTitle),
            pw.SizedBox(height: 8),
            for (final chart in charts) _chart(chart),
          ],
        ],
      ),
    );
    return doc.save();
  }

  pw.Widget _heading(String text) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.blueGrey300)),
    ),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.blueGrey900,
      ),
    ),
  );

  static const double _chartHeight = 110;
  static const double _axisWidth = 36;
  static const PdfColor _guideColour = PdfColor.fromInt(0xFFE65100);

  static String _number(double v) => v == v.roundToDouble()
      ? v.round().toString()
      : v.toStringAsFixed(1);

  pw.Widget _chart(ReportChart chart) {
    if (chart.labels.isEmpty) return pw.SizedBox();
    const small = pw.TextStyle(fontSize: 8, color: PdfColors.grey700);
    final mid = (chart.lo + chart.hi) / 2;
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            chart.title,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              for (final s in chart.series)
                _legend(PdfColor.fromInt(0xFF000000 | s.colour), s.name),
              if (chart.guide != null && chart.guideLabel != null)
                _legend(_guideColour, chart.guideLabel!),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: _axisWidth,
                height: _chartHeight,
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(_number(chart.hi), style: small),
                    pw.Text(_number(mid), style: small),
                    pw.Text(_number(chart.lo), style: small),
                  ],
                ),
              ),
              pw.SizedBox(width: 4),
              pw.Expanded(
                child: pw.SizedBox(
                  height: _chartHeight,
                  child: pw.CustomPaint(
                    painter: (canvas, size) => _paint(canvas, size, chart),
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 2),
          pw.Row(
            children: [
              pw.SizedBox(width: _axisWidth + 4),
              // Lines can have many readings: just the first and last date.
              if (chart.isLine)
                pw.Expanded(
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(chart.labels.first, style: small),
                      if (chart.labels.length > 1)
                        pw.Text(chart.labels.last, style: small),
                    ],
                  ),
                )
              else
                for (final label in chart.labels)
                  pw.Expanded(
                    child: pw.Text(
                      label,
                      textAlign: pw.TextAlign.center,
                      style: small,
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _legend(PdfColor colour, String name) => pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      pw.Container(width: 8, height: 8, color: colour),
      pw.SizedBox(width: 3),
      pw.Text(name, style: const pw.TextStyle(fontSize: 9)),
    ],
  );

  /// Draws [chart] with (0, 0) at the bottom left.
  void _paint(PdfGraphics canvas, PdfPoint size, ReportChart chart) {
    final width = size.x;
    final height = size.y;
    final count = chart.labels.length;
    if (count == 0 || width <= 0) return;
    final span = chart.hi - chart.lo == 0 ? 1.0 : chart.hi - chart.lo;
    double y(double v) =>
        ((v - chart.lo) / span * height).clamp(0, height).toDouble();
    final slot = width / count;

    canvas
      ..setStrokeColor(PdfColors.grey300)
      ..setLineWidth(0.5);
    for (final f in const [0.0, 0.5, 1.0]) {
      canvas
        ..moveTo(0, height * f)
        ..lineTo(width, height * f)
        ..strokePath();
    }

    if (!chart.isLine) {
      final bars = chart.series.length;
      final barWidth = slot * 0.7 / bars;
      for (var s = 0; s < bars; s++) {
        final series = chart.series[s];
        canvas.setFillColor(PdfColor.fromInt(0xFF000000 | series.colour));
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v == null || v <= 0) continue;
          canvas
            ..drawRect(
              i * slot + slot * 0.15 + s * barWidth,
              0,
              barWidth * 0.9,
              y(v),
            )
            ..fillPath();
        }
      }
    } else {
      for (final series in chart.series) {
        final colour = PdfColor.fromInt(0xFF000000 | series.colour);
        canvas
          ..setStrokeColor(colour)
          ..setFillColor(colour)
          ..setLineWidth(1.5);
        var started = false;
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v == null) continue;
          final x = (i + 0.5) * slot;
          if (started) {
            canvas.lineTo(x, y(v));
          } else {
            canvas.moveTo(x, y(v));
            started = true;
          }
        }
        if (started) canvas.strokePath();
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v == null) continue;
          canvas
            ..drawEllipse((i + 0.5) * slot, y(v), 2, 2)
            ..fillPath();
        }
      }
    }

    if (chart.guide case final guide?) {
      canvas
        ..setStrokeColor(_guideColour)
        ..setLineWidth(0.8)
        ..setLineDashPattern([3, 2])
        ..moveTo(0, y(guide))
        ..lineTo(width, y(guide))
        ..strokePath()
        ..setLineDashPattern();
    }
  }

  /// Opens the share sheet with the PDF as [fileName].
  Future<bool> share(Uint8List bytes, String fileName) =>
      Printing.sharePdf(bytes: bytes, filename: fileName);
}
