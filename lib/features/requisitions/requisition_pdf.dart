import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/requisitions_repository.dart';
import 'requisition_values.dart';

Future<Uint8List> requisitionPdf(
  SavedRequisition saved, {
  PdfPageFormat format = PdfPageFormat.a4,
}) async {
  saved.checkComplete();
  final header = saved.header;
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/pdf/roboto-regular.ttf'),
  );
  final bold = pw.Font.ttf(await rootBundle.load('assets/pdf/roboto-bold.ttf'));
  final doc = pw.Document(
    title: header.requisitionNo,
    author: header.preparedByName,
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final total = saved.lines.fold(
    BigInt.zero,
    (sum, line) => sum + lineAmount(line),
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${header.requisitionNo}   •   ${context.pageNumber} / ${context.pagesCount}',
        ),
      ),
      build: (_) => [
        pw.Header(level: 0, text: 'Purchase requisition'),
        pw.Text(header.requisitionNo, style: pw.TextStyle(font: bold)),
        pw.Text('Date: ${dateLabel(header.createdAt.toDate())}'),
        pw.Text('Prepared by: ${header.preparedByName}'),
        pw.Text('Trigger: ${triggerLabel(header.triggerType)}'),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: ['Item', 'Quantity', 'Est. unit price', 'Est. amount'],
          headerStyle: pw.TextStyle(font: bold),
          cellStyle: const pw.TextStyle(fontSize: 10),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 3,
          ),
          columnWidths: const {
            0: pw.FlexColumnWidth(2),
            1: pw.FlexColumnWidth(),
            2: pw.FlexColumnWidth(),
            3: pw.FlexColumnWidth(),
          },
          cellAlignments: {
            for (final col in [1, 2, 3]) col: pw.Alignment.centerRight,
          },
          data: [
            for (final line in saved.lines)
              [
                line.itemName,
                quantityLabel(line.quantityRequested, line.pricingUnit),
                priceLabel(line.estimatedUnitPrice, line.pricingUnit),
                amountPesos(lineAmount(line)),
              ],
          ],
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 12),
          child: pw.Text(
            'Estimated total: ${amountPesos(total)}',
            style: pw.TextStyle(font: bold),
          ),
        ),
        pw.Text('Notes', style: pw.TextStyle(font: bold)),
        pw.Text(
          header.notes.isEmpty ? '—' : header.notes,
          overflow: pw.TextOverflow.span,
        ),
        pw.Container(
          padding: const pw.EdgeInsets.only(top: 32),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Divider(),
                    pw.Text(
                      'Manager approval',
                      style: pw.TextStyle(font: bold),
                    ),
                    pw.Text('Signature over printed name'),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [pw.Divider(), pw.Text('Date')],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}
