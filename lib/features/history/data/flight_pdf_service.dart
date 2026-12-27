import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../data/models/flight_record.dart';

/// Génère et partage le rapport de vol en PDF côté application (EF-123, T-27).
abstract final class FlightPdfService {
  static String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} à $h:$min';
  }

  static String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  static Future<Uint8List> buildReportPdf(FlightRecord record) async {
    final doc = pw.Document();
    final forest = PdfColor.fromHex('#2F6B4F');
    final mint = PdfColor.fromHex('#E3F0E6');
    final yellow = PdfColor.fromHex('#F2B01E');
    final red = PdfColor.fromHex('#D64545');
    final orange = PdfColor.fromHex('#F0A03A');
    final purple = PdfColor.fromHex('#8B6FD6');

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // En-tête Brigi+ Scan
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: forest,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Brigi+ Scan',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Rapport de vol et de scan agricole',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: pw.BoxDecoration(
                        color: yellow,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        record.status.frenchLabel,
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Informations générales
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: mint,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _pdfInfoRow('Date du vol', _formatDate(record.startedAt)),
                    _pdfInfoRow('Drone utilisé', record.droneName),
                    _pdfInfoRow('Ferme', record.farmName),
                    _pdfInfoRow(
                      'Parcelle(s) scannée(s)',
                      record.scannedFields.join(', '),
                    ),
                    _pdfInfoRow('Durée', _formatDuration(record.durationS)),
                    _pdfInfoRow('Distance', '${record.distanceM.round()} m'),
                    _pdfInfoRow(
                      'Batterie',
                      '${record.batteryStart} % → ${record.batteryEnd} %',
                    ),
                    _pdfInfoRow('Identifiant', record.id),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Synthèse des alertes
              pw.Text(
                'Synthèse des anomalies (${record.totalAlerts})',
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: forest,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _pdfAlertBox('Parasites', record.pestCount, red),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _pdfAlertBox(
                      'Culture affaiblie',
                      record.unhealthyCount,
                      orange,
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _pdfAlertBox(
                      'Stress hydrique',
                      record.otherCount,
                      purple,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              // Liste détaillée des détections
              pw.Text(
                'Détail des détections',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: forest,
                ),
              ),
              pw.SizedBox(height: 8),
              if (record.detections.isEmpty)
                pw.Text(
                  'Aucune anomalie détectée lors de ce vol.',
                  style: const pw.TextStyle(fontSize: 11),
                )
              else
                pw.TableHelper.fromTextArray(
                  headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                  headerDecoration: pw.BoxDecoration(color: forest),
                  cellStyle: const pw.TextStyle(fontSize: 10),
                  headers: ['Type', 'Parcelle', 'Position (x, y)', 'Heure'],
                  data: record.detections
                      .map(
                        (d) => [
                          d.type.frenchLabel,
                          d.fieldName,
                          '${d.x.toStringAsFixed(2)}, ${d.y.toStringAsFixed(2)}',
                          '${d.detectedAt.hour.toString().padLeft(2, '0')}:${d.detectedAt.minute.toString().padLeft(2, '0')}:${d.detectedAt.second.toString().padLeft(2, '0')}',
                        ],
                      )
                      .toList(),
                ),
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey400),
              pw.Text(
                'Généré localement par Brigi+ Scan (ECES Pointe-Noire).',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          ),
          pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  static pw.Widget _pdfAlertBox(String label, int count, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: color, width: 1.5),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            '$count',
            style: pw.TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  /// Génère le PDF et ouvre la feuille de partage / impression système.
  static Future<void> shareReport(FlightRecord record) async {
    final bytes = await buildReportPdf(record);
    final shortId = record.id.length >= 8 ? record.id.substring(0, 8) : record.id;
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'rapport_brigi_scan_$shortId.pdf',
    );
  }
}
