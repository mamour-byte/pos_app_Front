import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/sale.dart';

class PdfService {
  // Palette sobre : un seul accent + des gris.
  static const _accent = PdfColor.fromInt(0xFF1E293B); // slate-800
  static const _muted = PdfColor.fromInt(0xFF64748B); // slate-500
  static const _line = PdfColor.fromInt(0xFFE2E8F0); // slate-200
  static const _surface = PdfColor.fromInt(0xFFF8FAFC); // slate-50

  static final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final _currencyFormat = NumberFormat.currency(locale: 'fr_FR', symbol: 'F');

  /// Construit le contenu de la facture (partagé entre partage et impression).
  static pw.Widget _buildInvoiceContent(Sale sale, String companyName, {CustomerInfo? customerInfo}) {
    final totalItems = sale.products.fold<int>(0, (sum, item) => sum + item.quantity);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // ---------- En-tête ----------
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  companyName,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: _accent,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'FACTURE',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _muted,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  '#${sale.id.substring(0, 8).toUpperCase()}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: _accent,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _dateFormat.format(sale.createdAt),
                  style: pw.TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
          ],
        ),

        pw.SizedBox(height: 20),
        pw.Divider(color: _line, thickness: 1),
        pw.SizedBox(height: 20),

        if (customerInfo != null && customerInfo.name.isNotEmpty) ...[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'FACTURÉ À :',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: _muted,
                      letterSpacing: 1,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    customerInfo.name,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _accent,
                    ),
                  ),
                  if (customerInfo.address != null && customerInfo.address!.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      customerInfo.address!,
                      style: pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ],
                  if (customerInfo.phone != null && customerInfo.phone!.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Tél : ${customerInfo.phone!}',
                      style: pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ],
                  if (customerInfo.email != null && customerInfo.email!.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Email : ${customerInfo.email!}',
                      style: pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ],
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Divider(color: _line, thickness: 0.5),
          pw.SizedBox(height: 20),
        ],

        // ---------- Tableau des produits (lignes fines, pas de grille) ----------
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(4),
            1: pw.FlexColumnWidth(1.2),
            2: pw.FlexColumnWidth(2),
            3: pw.FlexColumnWidth(2),
          },
          children: [
            // En-tête de colonnes
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: _line, width: 1)),
              ),
              children: [
                _headerCell('Produit', align: pw.Alignment.centerLeft),
                _headerCell('Qté', align: pw.Alignment.center),
                _headerCell('Prix unit.', align: pw.Alignment.centerRight),
                _headerCell('Sous-total', align: pw.Alignment.centerRight),
              ],
            ),
            // Lignes produits
            ...sale.products.map((item) {
              return pw.TableRow(
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
                ),
                children: [
                  _bodyCell(
                    item.product?.name ?? 'Produit non défini',
                    align: pw.Alignment.centerLeft,
                    bold: true,
                  ),
                  _bodyCell('${item.quantity}', align: pw.Alignment.center),
                  _bodyCell(_currencyFormat.format(item.price), align: pw.Alignment.centerRight),
                  _bodyCell(
                    _currencyFormat.format(item.subtotal),
                    align: pw.Alignment.centerRight,
                    bold: true,
                  ),
                ],
              );
            }),
          ],
        ),

        pw.SizedBox(height: 24),

        // ---------- Total (encadré léger) ----------
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Container(
              width: 200,
              padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: pw.BoxDecoration(
                color: _surface,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: _muted,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    _currencyFormat.format(sale.total),
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: _accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 32),
        pw.Divider(color: _line, thickness: 1),
        pw.SizedBox(height: 12),

        // ---------- Pied de page ----------
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Merci de votre confiance !',
              style: pw.TextStyle(
                fontSize: 10,
                fontStyle: pw.FontStyle.italic,
                color: _muted,
              ),
            ),
            pw.Text(
              '${sale.products.length} article(s) • $totalItems unité(s)',
              style: pw.TextStyle(fontSize: 9, color: _muted),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _headerCell(String text, {required pw.Alignment align}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            color: _muted,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  static pw.Widget _bodyCell(String text, {required pw.Alignment align, bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: _accent,
          ),
        ),
      ),
    );
  }

  static pw.Document _buildDocument(Sale sale, {String? companyName, CustomerInfo? customerInfo}) {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (pw.Context context) => _buildInvoiceContent(
          sale,
          companyName ?? 'SEN POS',
          customerInfo: customerInfo,
        ),
      ),
    );
    return pdf;
  }

  static Future<void> generateAndShareInvoice(Sale sale, {String? companyName, CustomerInfo? customerInfo}) async {
    final pdf = _buildDocument(sale, companyName: companyName, customerInfo: customerInfo);
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'facture_${sale.id.substring(0, 8)}.pdf',
    );
  }

  static Future<void> printInvoice(Sale sale, {String? companyName, CustomerInfo? customerInfo}) async {
    final pdf = _buildDocument(sale, companyName: companyName, customerInfo: customerInfo);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}

class CustomerInfo {
  final String name;
  final String? phone;
  final String? address;
  final String? email;

  const CustomerInfo({
    required this.name,
    this.phone,
    this.address,
    this.email,
  });
}