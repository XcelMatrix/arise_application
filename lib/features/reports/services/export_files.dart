import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:arise_application/core/utils/time_format.dart';

/// Shared helpers for every export: write a PDF or CSV to a temporary file
/// and hand it to the phone's share sheet (save to Files, Drive, email...).
class ExportFiles {
  static String two(int n) => n.toString().padLeft(2, '0');

  static String date(DateTime t) => '${t.year}-${two(t.month)}-${two(t.day)}';

  static String dateTime(DateTime t) => '${date(t)} ${TimeFormat.clock(t)}';

  /// File name for every export, e.g. ARISE_Attendance_Summary_2026-12-05_0830
  static String stem(String name, DateTime t) =>
      'ARISE_${name}_${date(t)}_${two(t.hour)}${two(t.minute)}';

  static String csvCell(Object? v) {
    final s = '${v ?? ''}';
    final needsQuotes = s.contains(',') || s.contains('"') || s.contains('\n');
    // stop spreadsheet formulas from running
    final safe = RegExp(r'^[=+\-@]').hasMatch(s) ? "'$s" : s;
    return needsQuotes || safe != s ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  /// UTF-8 with a BOM so Excel reads accents (ñ, ...) correctly.
  static String csv(List<List<Object?>> rows) =>
      '﻿${rows.map((r) => r.map(csvCell).join(',')).join('\r\n')}\r\n';

  static Future<File> _write(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  static Future<void> shareCsv(
      String fileStem, List<List<Object?>> rows, String subject) async {
    final f = await _write('$fileStem.csv', utf8.encode(csv(rows)));
    await SharePlus.instance.share(ShareParams(
        files: [XFile(f.path, mimeType: 'text/csv')], subject: subject));
  }

  static Future<void> sharePdf(
      String fileStem, pw.Document doc, String subject) async {
    await loadLogos(); // the page header uses them, built while saving
    final f = await _write('$fileStem.pdf', await doc.save());
    await SharePlus.instance.share(ShareParams(
        files: [XFile(f.path, mimeType: 'application/pdf')], subject: subject));
  }

  // ---- PDF look: ARISE dark cyan, icon + text logo, clear tables ----
  static const cyan = PdfColor.fromInt(0xFF3C6E87);
  static const cyanLight = PdfColor.fromInt(0xFFE4F2F9);
  static const ink = PdfColor.fromInt(0xFF1F2A30);
  static const muted = PdfColor.fromInt(0xFF5D6B73);

  static pw.MemoryImage? _icon;
  static pw.MemoryImage? _logo;

  /// Loads the ARISE icon and text logo (if the files are missing the PDF
  /// simply shows the name as text).
  static Future<void> loadLogos() async {
    try {
      _icon ??= pw.MemoryImage(
          (await rootBundle.load('assets/icons/icon.png')).buffer.asUint8List());
    } catch (_) {}
    try {
      _logo ??= pw.MemoryImage(
          (await rootBundle.load('assets/logo.png')).buffer.asUint8List());
    } catch (_) {}
  }

  /// Top of every page: icon and text logo on the left, a cyan line below.
  static pw.Widget _pageHeader(String tag) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: cyan, width: 1.5))),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (_icon != null) pw.Image(_icon!, height: 30),
            if (_icon != null) pw.SizedBox(width: 8),
            _logo != null
                ? pw.Image(_logo!, height: 22)
                : pw.Text('ARISE',
                    style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: cyan)),
            pw.Spacer(),
            pw.Text(tag, style: const pw.TextStyle(fontSize: 9, color: muted)),
          ],
        ),
      );

  /// Dark cyan title banner.
  static pw.Widget h1(String t) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: pw.BoxDecoration(
          color: cyan,
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Text(_titleCase(t),
            style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white)),
      );

  static const _small = {
    'a', 'an', 'the', 'and', 'or', 'of', 'in', 'on', 'at', 'to', 'for', 'by',
    'with', 'from', 'ng', 'sa', 'ang', 'mga', 'na', 'o', 'ay', 'para',
  };

  /// "Attendance summary" -> "Attendance Summary" (small words stay lowercase)
  static String _titleCase(String t) {
    final words = t.trim().split(RegExp(r'\s+'));
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (w.isEmpty || (i > 0 && _small.contains(w.toLowerCase()))) continue;
      words[i] = w[0].toUpperCase() + w.substring(1);
    }
    return words.join(' ');
  }

  /// Label / value pairs in a light cyan box (period, date created, totals).
  static pw.Widget meta(List<List<String>> pairs) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: pw.BoxDecoration(
          color: cyanLight,
          border: pw.Border.all(color: cyan, width: 0.8),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Wrap(
          spacing: 30,
          runSpacing: 8,
          children: [
            for (final p in pairs)
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(p[0],
                      style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: cyan)),
                  pw.SizedBox(height: 2),
                  pw.Text(p[1],
                      style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: ink)),
                ],
              ),
          ],
        ),
      );

  /// Section heading.
  static pw.Widget h2(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 20, bottom: 8),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontSize: 15, fontWeight: pw.FontWeight.bold, color: cyan)),
      );

  /// Plain body text line.
  static pw.Widget line(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child:
            pw.Text(t, style: const pw.TextStyle(fontSize: 10.5, color: ink)),
      );

  static pw.Widget table(List<String> headers, List<List<String>> data) =>
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: data,
        cellAlignment: pw.Alignment.centerLeft,
        headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
            color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: cyan),
        cellStyle: const pw.TextStyle(fontSize: 10, color: ink),
        cellPadding:
            const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        border: pw.TableBorder(
          horizontalInside: const pw.BorderSide(color: cyanLight, width: 0.8),
          bottom: const pw.BorderSide(color: cyan, width: 1),
        ),
        oddRowDecoration: const pw.BoxDecoration(color: cyanLight),
      );

  static pw.Document document(List<pw.Widget> Function(pw.Context) build) {
    final doc = pw.Document(
        title: 'ARISE',
        author: 'ARISE',
        creator: 'ARISE');
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 34),
      header: (ctx) => _pageHeader(''),
      footer: (ctx) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: cyan, width: 1))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('ARISE  |  ${date(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 9, color: muted)),
            pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
                style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: cyan)),
          ],
        ),
      ),
      build: build,
    ));
    return doc;
  }
}
