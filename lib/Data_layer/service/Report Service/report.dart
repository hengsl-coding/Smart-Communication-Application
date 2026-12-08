import 'dart:typed_data';

import '../../../External_services/Report/report_pdf.dart';

export '../../../External_services/Report/report_pdf.dart'
    show ReportChart, ReportSection, ReportSeries;

/// Builds a health report as a PDF and shares it.
class ReportService {
  const ReportService([this._pdf = const ReportPdfExternal()]);

  final ReportPdfExternal _pdf;

  /// The PDF for [title], [subtitle] and [sections].
  Future<Uint8List> build({
    required String title,
    required String subtitle,
    required List<ReportSection> sections,
    required String footer,
    String chartsTitle = '',
    List<ReportChart> charts = const [],
  }) => _pdf.build(
    title: title,
    subtitle: subtitle,
    sections: sections,
    footer: footer,
    chartsTitle: chartsTitle,
    charts: charts,
  );

  Future<bool> share(Uint8List bytes, String fileName) =>
      _pdf.share(bytes, fileName);
}
