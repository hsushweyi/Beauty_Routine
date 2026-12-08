import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import 'sandbox_file_service.dart';
import 'streak_service.dart';

/// NFR-5.2: Routine မှတ်တမ်းများ၊ Product List နှင့် Skin Progress များကို
/// CSV သို့မဟုတ် PDF အဖြစ် ထုတ်ယူ၍ အရေပြားဆရာဝန်ထံ မျှဝေပေးပို့နိုင်သည့် Export Service ဖြစ်သည်။
class ExportService {
  final SandboxFileService _fileService;
  final StreakService _streakService;

  ExportService(this._fileService, {StreakService? streakService})
      : _streakService = streakService ?? const StreakService();

  /// CSV Format String ကို တည်ဆောက်ပေးသည်။ (Unit Test တွင် တိုက်ရိုက်စစ်ဆေးနိုင်သည်)
  String buildCsvContent({
    required List<CompletionLogModel> logs,
    required List<ProductModel> products,
  }) {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final rows = <List<dynamic>>[
      ['=== SKINCARE COMPLETION LOGS ==='],
      ['Date', 'Routine', 'Duration (s)', 'Products Used', 'Skin Mood', 'Notes'],
      ...logs.where((l) => !l.isDeleted).map(
            (l) => [
              df.format(l.completedAt.toLocal()),
              l.routineName,
              l.totalDurationSeconds,
              l.productsUsed.join('; '),
              l.skinConditionEmoji,
              l.notes ?? '',
            ],
          ),
      [],
      ['=== PRODUCT SHELF & PAO STATUS ==='],
      ['Brand', 'Product Name', 'Category', 'Active Ingredients', 'Opened Date', 'PAO (Months)', 'Status', 'Days Left'],
      ...products.where((p) => !p.isDeleted).map(
            (p) => [
              p.brand,
              p.name,
              p.category.apiValue,
              p.activeIngredients.join('; '),
              p.openedDate != null ? DateFormat('yyyy-MM-dd').format(p.openedDate!.toLocal()) : 'Unopened',
              p.paoMonths,
              p.expiryStatus().apiValue,
              p.daysRemaining()?.toString() ?? '-',
            ],
          ),
    ];
    return const ListToCsvConverter().convert(rows);
  }

  /// CSV ဖိုင်ကို Sandboxed Exports Folder ထဲသို့ ထုတ်ယူသိမ်းဆည်းသည်။
  Future<File> exportToCsv({
    required List<CompletionLogModel> logs,
    required List<ProductModel> products,
  }) async {
    final csvString = buildCsvContent(logs: logs, products: products);
    final bytes = Uint8List.fromList(utf8.encode(csvString));
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _fileService.writeExportFile('skincare_report_$stamp.csv', bytes);
  }

  /// PDF Report Bytes ကို တည်ဆောက်ပေးသည်။
  Future<Uint8List> buildPdfBytes({
    required List<CompletionLogModel> logs,
    required List<ProductModel> products,
  }) async {
    final doc = pw.Document();
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final streak = _streakService.calculate(logs);
    final activeLogs = logs.where((l) => !l.isDeleted).take(40).toList();
    final activeProducts = products.where((p) => !p.isDeleted).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Skincare Routine & Dermatologist Report',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(
            'Generated: ${df.format(DateTime.now())} | Current Streak: ${streak.currentStreak} days | Longest: ${streak.longestStreak} days | Total Logs: ${streak.totalCompletions}',
          ),
          pw.SizedBox(height: 16),
          pw.Text('Product Shelf & PAO Expiry Status', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (activeProducts.isEmpty)
            pw.Text('No products recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Brand', 'Product', 'Category', 'Actives', 'PAO', 'Status'],
              data: activeProducts
                  .map(
                    (p) => [
                      p.brand,
                      p.name,
                      p.category.apiValue,
                      p.activeIngredients.join(', '),
                      '${p.paoMonths}M',
                      p.expiryStatus().apiValue,
                    ],
                  )
                  .toList(),
            ),
          pw.SizedBox(height: 18),
          pw.Text('Recent Routine Completion Logs', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (activeLogs.isEmpty)
            pw.Text('No completion logs recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Routine', 'Duration', 'Products', 'Notes'],
              data: activeLogs
                  .map(
                    (l) => [
                      df.format(l.completedAt.toLocal()),
                      l.routineName,
                      '${l.totalDurationSeconds}s',
                      l.productsUsed.join(', '),
                      l.notes ?? '-',
                    ],
                  )
                  .toList(),
            ),
        ],
      ),
    );
    return doc.save();
  }

  /// PDF ဖိုင်ကို Sandboxed Exports Folder ထဲသို့ ထုတ်ယူသိမ်းဆည်းသည်။
  Future<File> exportToPdf({
    required List<CompletionLogModel> logs,
    required List<ProductModel> products,
  }) async {
    final bytes = await buildPdfBytes(logs: logs, products: products);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _fileService.writeExportFile('skincare_report_$stamp.pdf', bytes);
  }

  /// ထုတ်ယူထားသော CSV/PDF ဖိုင်ကို Share Sheet မှတစ်ဆင့် ပေးပို့သည်။
  Future<void> shareFile(File file, {String? subject}) async {
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }
}
