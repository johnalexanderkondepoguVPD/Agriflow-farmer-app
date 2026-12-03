import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';

class NativePdfGenerator {
  static Future<File> generateAndSaveTransactionPDF({
    required String farmerName,
    required String address,
    required List<Map<String, dynamic>> transactions,
  }) async {
    final pdf = pw.Document();

    final fontBold = await PdfGoogleFonts.manropeBold();
    final fontRegular = await PdfGoogleFonts.manropeRegular();
    final fontMono = await PdfGoogleFonts.jetBrainsMonoRegular();

    double totalCredits = 0;
    double totalDebits = 0;

    for (var tx in transactions) {
      final rawAmt = tx['amount'] ?? tx['total_price'] ?? 0;
      final amt = rawAmt is num ? rawAmt.toDouble() : (double.tryParse(rawAmt.toString()) ?? 0.0);
      final dir = (tx['direction'] ?? tx['type'] ?? 'credit').toString().toLowerCase();
      if (dir == 'credit') {
        totalCredits += amt;
      } else {
        totalDebits += amt;
      }
    }

    final netBalance = totalCredits - totalDebits;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF15302A), // AppColors.forest
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SRI SIVA SAI SEEDS — FARMER PORTAL',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 14,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Official Transaction History & Financial Statement Report',
                          style: pw.TextStyle(
                            font: fontRegular,
                            fontSize: 9,
                            color: const PdfColor.fromInt(0xFF7BC79A),
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      'TOTAL TXNS: ${transactions.length}',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 10,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // Farmer Metadata
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Farmer Name: $farmerName', style: pw.TextStyle(font: fontBold, fontSize: 10)),
                      pw.Text('Location: $address', style: pw.TextStyle(font: fontRegular, fontSize: 9)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Generated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                        style: pw.TextStyle(font: fontRegular, fontSize: 9),
                      ),
                      pw.Text('Format: Native Binary %PDF-1.4', style: pw.TextStyle(font: fontMono, fontSize: 8)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5, color: PdfColors.grey400),
              pw.SizedBox(height: 8),
            ],
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Sri Siva Sai Seeds — System Generated Report',
                  style: pw.TextStyle(font: fontRegular, fontSize: 8, color: PdfColors.grey600),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: pw.TextStyle(font: fontRegular, fontSize: 8, color: PdfColors.grey600),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // Summary Box
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFF3F6EC),
                border: pw.Border.all(color: const PdfColor.fromInt(0xFFE1E8D8)),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text('Total Earned (Credits)', style: pw.TextStyle(font: fontRegular, fontSize: 8)),
                      pw.Text('Rs. ${totalCredits.toStringAsFixed(2)}', style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.green800)),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Total Spent (Debits)', style: pw.TextStyle(font: fontRegular, fontSize: 8)),
                      pw.Text('Rs. ${totalDebits.toStringAsFixed(2)}', style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.red800)),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Net Balance', style: pw.TextStyle(font: fontRegular, fontSize: 8)),
                      pw.Text('Rs. ${netBalance.toStringAsFixed(2)}', style: pw.TextStyle(font: fontBold, fontSize: 12, color: const PdfColor.fromInt(0xFF15302A))),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Transaction Table
            pw.TableHelper.fromTextArray(
              context: context,
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headerStyle: pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF2E7D5B)),
              cellStyle: pw.TextStyle(font: fontRegular, fontSize: 8),
              cellAlignment: pw.Alignment.centerLeft,
              headers: <String>['Txn ID', 'Date', 'Description', 'Type', 'Amount (INR)', 'Status'],
              data: transactions.asMap().entries.map((entry) {
                final index = entry.key;
                final t = entry.value;
                final inv = t['invoice_number']?.toString();
                final rawId = (t['id'] ?? t['transaction_id'] ?? '').toString();
                final id = (inv != null && inv.isNotEmpty)
                    ? inv
                    : (rawId.length >= 8 ? rawId.substring(0, 8).toUpperCase() : 'TXN-${index + 1}');

                final rawDate = (t['created_at'] ?? t['date'] ?? '').toString();
                final date = rawDate.contains('T') ? rawDate.split('T')[0] : (rawDate.isNotEmpty ? rawDate : 'N/A');

                final desc = (t['description'] ?? t['title'] ?? 'Transaction').toString();
                final refType = (t['reference_type'] ?? t['type'] ?? 'OTHER').toString().replaceAll('_', ' ').toUpperCase();

                final dir = (t['direction'] ?? 'credit').toString().toLowerCase();
                final rawAmtNum = t['amount'] ?? t['total_price'] ?? 0;
                final amtNum = rawAmtNum is num ? rawAmtNum.toDouble() : (double.tryParse(rawAmtNum.toString()) ?? 0.0);
                final prefix = dir == 'credit' ? '+' : '-';
                final amountStr = '$prefix Rs. ${amtNum.toStringAsFixed(2)}';

                final status = (t['status'] ?? 'completed').toString().toLowerCase();
                return [id, date, desc, refType, amountStr, status];
              }).toList(),
            ),
          ];
        },
      ),
    );

    // Save to private app documents storage
    final outputDir = await getApplicationDocumentsDirectory();
    final file = File('${outputDir.path}/Transaction_Statement_${DateTime.now().millisecondsSinceEpoch}.pdf');
    final bytes = await pdf.save();
    await file.writeAsBytes(bytes);

    return file;
  }
}
