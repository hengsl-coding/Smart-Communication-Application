import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import '../../../External_services/Report/report_pdf.dart';

export '../../../External_services/Report/report_pdf.dart'
    show ReportChart, ReportSection, ReportSeries;

/// The elderly user's own health report: everything on the Health tab
/// (steps, sleep, screen time, food and readings) as charts, and as a PDF
/// to share with family or a doctor.
class HealthReportViewModel {
  HealthReportViewModel({
    required this._summary,
    this._reports = const ReportPdfExternal(),
  });

  /// The data as it would be shared with caregivers; `null` when signed out.
  final WellbeingSummary? Function() _summary;
  final ReportPdfExternal _reports;

  WellbeingSummary? summary() => _summary();

  /// Makes the PDF and opens the share sheet. `false` if that failed.
  Future<bool> share({
    required String title,
    required String subtitle,
    required List<ReportSection> sections,
    required String chartsTitle,
    required List<ReportChart> charts,
    required String footer,
    required String fileName,
  }) async {
    try {
      final Uint8List bytes = await _reports.build(
        title: title,
        subtitle: subtitle,
        sections: sections,
        footer: footer,
        chartsTitle: chartsTitle,
        charts: charts,
      );
      return await _reports.share(bytes, fileName);
    } catch (e) {
      debugPrint('Health report not shared: $e');
      return false;
    }
  }
}
