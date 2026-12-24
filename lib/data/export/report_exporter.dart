/// Exports report tables to CSV, PDF (with embedded Arabic-capable font), and
/// XLSX. Export is read-only and never alters accounting data.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:muss/presentation/features/reports/report_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/widgets.dart';
import 'package:printing/printing.dart';

class ReportExporter {
  const ReportExporter();

  Uint8List csvBytes(ReportTable table) =>
      Uint8List.fromList(<int>[...utf8Bom, ...utf8.encode(table.toCsv())]);

  static const List<int> utf8Bom = <int>[0xEF, 0xBB, 0xBF];

  Future<Uint8List> pdfBytes(ReportTable table, {bool rtl = true}) async {
    final pw.Font font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'),
    );
    final pw.Document document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        header: (pw.Context context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            table.title,
            style: pw.TextStyle(
              font: font,
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        build: (pw.Context context) => <pw.Widget>[
          pw.Table.fromTextArray(
            headers: table.headers,
            data: table.rows,
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey50,
            ),
            headerStyle: pw.TextStyle(
              font: font,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: pw.TextStyle(font: font, fontSize: 8),
            cellAlignments: <int, pw.Alignment>{
              for (int i = 0; i < table.headers.length; i++)
                i: i >= table.headers.length - 2
                    ? pw.Alignment.centerRight
                    : pw.Alignment.centerLeft,
            },
          ),
          if (table.totals.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 10),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: <pw.Widget>[
                  pw.Text(
                    table.totals.join('   '),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
        footer: (pw.Context context) => pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text(
            'MUSS · ${context.pageNumber}/${context.pagesCount}',
            style: pw.TextStyle(font: font, fontSize: 8),
          ),
        ),
      ),
    );
    return document.save();
  }

  Future<File> writeCsv(
    ReportTable table,
    Directory directory,
    String name,
  ) async {
    final File file = File(p.join(directory.path, '${_slug(name)}.csv'));
    await file.writeAsBytes(csvBytes(table));
    return file;
  }

  Future<File> writeXlsx(
    ReportTable table,
    Directory directory,
    String name,
  ) async {
    final Excel excel = Excel.createExcel();
    final String defaultSheet = excel.getDefaultSheet()!;
    excel.rename(defaultSheet, 'Report');
    final Sheet sheet = excel['Report'];
    void writeRow(int index, List<String> cells) {
      for (int col = 0; col < cells.length; col++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: index))
            .value = TextCellValue(
          cells[col],
        );
      }
    }

    writeRow(0, <String>[table.title]);
    writeRow(1, table.headers);
    for (int row = 0; row < table.rows.length; row++) {
      writeRow(row + 2, table.rows[row]);
    }
    if (table.totals.isNotEmpty) {
      writeRow(table.rows.length + 2, table.totals);
    }
    final List<int>? bytes = excel.encode();
    if (bytes == null)
      throw const FileSystemException('Unable to encode XLSX report');
    final File file = File(p.join(directory.path, '${_slug(name)}.xlsx'));
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> printOrSharePdf(ReportTable table, {bool rtl = true}) async {
    final Uint8List bytes = await pdfBytes(table, rtl: rtl);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => bytes);
  }

  static String _slug(String value) {
    final String cleaned = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'report' : cleaned;
  }
}
