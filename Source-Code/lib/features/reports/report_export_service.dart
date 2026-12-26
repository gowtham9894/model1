import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import 'report_models.dart';

class ReportExportService {
  const ReportExportService();

  String generateCsv(ReportsAnalytics report) {
    final rows = <List<Object?>>[
      ['PowerPlan Report'],
      ['Period', _date(report.periodStart), _date(report.periodEnd)],
      ['Generated', _date(DateTime.now())],
      [],
      ['Monthly consumption'],
      ['Month', 'Actual kWh', 'Forecast kWh'],
      for (final item in report.consumption)
        [
          _month(item.month),
          item.actualKwh?.toStringAsFixed(1) ?? '',
          item.forecastKwh?.toStringAsFixed(1) ?? '',
        ],
      [],
      ['Monthly bills'],
      ['Month', 'Actual bill', 'Estimated bill'],
      for (final item in report.bills)
        [
          _month(item.month),
          item.actualAmount?.toStringAsFixed(2) ?? '',
          item.estimatedAmount?.toStringAsFixed(2) ?? '',
        ],
      [],
      ['Appliance category estimates'],
      ['Category', 'Estimated kWh'],
      for (final item in report.categories)
        [item.category.label, item.estimatedKwh.toStringAsFixed(1)],
      [],
      ['Summary'],
      [
        'Total actual consumption kWh',
        report.summary.totalConsumption.toStringAsFixed(1)
      ],
      [
        'Average monthly consumption kWh',
        report.summary.averageConsumption?.toStringAsFixed(1) ?? ''
      ],
      ['Total bills', report.summary.totalBills.toString()],
      ['Average bill', report.summary.averageBill?.toStringAsFixed(2) ?? ''],
      ['Highest bill', report.summary.highestBill?.toStringAsFixed(2) ?? ''],
      ['Lowest bill', report.summary.lowestBill?.toStringAsFixed(2) ?? ''],
    ];
    return rows.map((row) => row.map(_csvCell).join(',')).join('\n');
  }

  Future<Uint8List> generatePdf(
    ReportsAnalytics report, {
    DateTime? generatedAt,
  }) async {
    final document = pw.Document();
    final generated = generatedAt ?? DateTime.now();
    final summary = report.summary;

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'PowerPlan',
            style: const pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.teal700,
            ),
          ),
          pw.Text(
            'Reports and Analytics',
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
              'Reporting period: ${_date(report.periodStart)} - ${_date(report.periodEnd)}'),
          pw.Text('Generated: ${_date(generated)}'),
          pw.SizedBox(height: 16),
          pw.Text(
            'Overview',
            style: const pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Bullet(
              text:
                  'Actual meter consumption: ${summary.totalConsumption.toStringAsFixed(1)} kWh'),
          pw.Bullet(
              text:
                  'Average monthly consumption: ${_optional(summary.averageConsumption, ' kWh')}'),
          pw.Bullet(
              text:
                  'Recorded bills: ${summary.totalBills}; average bill: ${_optional(summary.averageBill, '')}'),
          pw.Bullet(
              text:
                  'Highest bill: ${_optional(summary.highestBill, '')}; lowest bill: ${_optional(summary.lowestBill, '')}'),
          pw.Bullet(
              text:
                  'Active appliances: ${summary.activeAppliances} of ${summary.registeredAppliances}'),
          pw.SizedBox(height: 12),
          pw.Text(
            'Monthly consumption',
            style: const pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.TableHelper.fromTextArray(
            headers: const ['Month', 'Actual kWh', 'Forecast kWh'],
            data: report.consumption
                .map(
                  (item) => [
                    _month(item.month),
                    item.actualKwh?.toStringAsFixed(1) ?? 'No data',
                    item.forecastKwh?.toStringAsFixed(1) ?? 'No forecast',
                  ],
                )
                .toList(),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellAlignments: {
              1: const pw.Alignment(1, 0),
              2: const pw.Alignment(1, 0),
            },
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Monthly bills',
            style: const pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.TableHelper.fromTextArray(
            headers: const ['Month', 'Actual / saved bill', 'Estimated bill'],
            data: report.bills
                .map(
                  (item) => [
                    _month(item.month),
                    item.actualAmount?.toStringAsFixed(2) ?? 'No actual record',
                    item.estimatedAmount?.toStringAsFixed(2) ?? 'No estimate',
                  ],
                )
                .toList(),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Appliance estimated consumption',
            style: const pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.TableHelper.fromTextArray(
            headers: const ['Category', 'Estimated kWh'],
            data: report.categories
                .map(
                  (item) => [
                    item.category.label,
                    item.estimatedKwh.toStringAsFixed(1),
                  ],
                )
                .toList(),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellAlignments: {1: pw.Alignment.centerRight},
          ),
        ],
      ),
    );

    return document.save();
  }

  static String _csvCell(Object? value) {
    final text = value?.toString() ?? '';
    if (text.contains(',') || text.contains('"') || text.contains('\n')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String _optional(double? value, String suffix) => value == null
      ? 'No data'
      : '${value.toStringAsFixed(suffix.isEmpty ? 2 : 1)}$suffix';

  static String _month(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  static String _date(DateTime date) => Formatters.date(date);
}
