import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  static Future<void> generatePrescriptionPdf({
    required Map<String, dynamic> appointmentData,
  }) async {
    final pdf = pw.Document();
    pw.ThemeData? theme;
    try {
      final font = await PdfGoogleFonts.robotoRegular();
      final fontBold = await PdfGoogleFonts.robotoBold();
      theme = pw.ThemeData.withFont(
        base: font,
        bold: fontBold,
      );
    } catch (_) {
      // Fallback to default if offline
    }

    final date = appointmentData['time'] != null
        ? DateFormat(
            'dd MMM yyyy',
          ).format(DateTime.parse(appointmentData['time']))
        : 'N/A';

    pdf.addPage(
      pw.Page(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'MedSync Prescription',
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          appointmentData['hospitalName'] ??
                              'General Medical Center',
                          style: const pw.TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('Date: $date'),
                        pw.Text(
                          'ID: ${appointmentData['id']?.substring(0, 8) ?? 'N/A'}',
                        ),
                      ],
                    ),
                  ],
                ),
                pw.Divider(thickness: 2),
                pw.SizedBox(height: 20),

                // Patient Info
                pw.Text(
                  'Patient Details',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text('Name: ${appointmentData['patientName'] ?? 'Unknown'}'),
                pw.Text(
                  'Age: ${appointmentData['patientAge']?.toString() ?? appointmentData['age']?.toString() ?? 'N/A'}',
                ),
                pw.Text(
                  'History: ${appointmentData['patientHistory'] ?? 'None'}',
                ),
                pw.SizedBox(height: 12),
                pw.Text(
                  'Reported Symptoms:',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(appointmentData['patientSymptoms'] ?? 'None'),
                pw.SizedBox(height: 24),

                // AI Suggested Triage
                pw.Text(
                  'Initial AI Analysis',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue50,
                    border: pw.Border.all(color: PdfColors.blue200),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(8),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _buildPdfDetailRow(
                        'Suggested Remedy',
                        appointmentData['ai_remedy'] ?? 'N/A',
                      ),
                      pw.SizedBox(height: 6),
                      _buildPdfDetailRow(
                        'Specified Medicine',
                        appointmentData['ai_medicine'] ?? 'N/A',
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 24),

                // Doctor's Final Advice
                pw.Text(
                  'Doctor\'s Medical Advice',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green800,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.green50,
                    border: pw.Border.all(color: PdfColors.green200),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(8),
                    ),
                  ),
                  child: pw.Text(
                    appointmentData['doctor_opinion']?.isNotEmpty == true
                        ? appointmentData['doctor_opinion']
                        : 'The doctor has reviewed and confirmed the AI-led triage suggestion. Follow the remedy and medicine listed above.',
                    style: pw.TextStyle(fontSize: 13, lineSpacing: 4),
                  ),
                ),

                pw.SizedBox(height: 32),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    children: [
                      pw.SizedBox(width: 150, child: pw.Divider()),
                      pw.Text(
                        'Dr. ${appointmentData['doctorName'] ?? 'Medical Professional'}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Authorized Signature',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
                pw.Divider(),
                pw.Align(
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'This is a digitally generated prescription from MedSync AI.',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  static pw.Widget _buildPdfDetailRow(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 10,
            color: PdfColors.grey700,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(value, style: const pw.TextStyle(fontSize: 12)),
      ],
    );
  }
}
