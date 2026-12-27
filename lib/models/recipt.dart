import 'package:easy_localization/easy_localization.dart';
import 'package:esc_pos_printer_plus/esc_pos_printer_plus.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flow/models/product.dart';

class ReceiptPrinter {
  static NetworkPrinter? _printer;
  static bool _isConnected = false;
  static String? _printerIp;

  // Configuration de l'imprimante
  static Future<bool> connectPrinter(String ip, {int port = 9100}) async {
    try {
      _printerIp = ip;
      const PaperSize paper = PaperSize.mm80;
      final profile = await CapabilityProfile.load();

      _printer = NetworkPrinter(paper, profile);
      final PosPrintResult result = await _printer!.connect(ip, port: port);

      _isConnected = (result == PosPrintResult.success);
      print('🖨️ Connexion imprimante: ${_isConnected ? 'Réussie' : 'Échec'}');
      return _isConnected;
    } catch (e) {
      print('❌ Erreur de connexion imprimante: $e');
      _isConnected = false;
      return false;
    }
  }

  // Vérifier et reconnecter si nécessaire
  static Future<bool> ensureConnection() async {
    if (_isConnected && _printer != null) return true;

    if (_printerIp != null) {
      return await connectPrinter(_printerIp!);
    }

    return false;
  }

  // Génération et impression du ticket
  static Future<bool> printReceipt({
    required List<Product> products,
    required String storeName,
    required String storeAddress,
    required String cashierName,
    String? transactionId,
    String? phoneNumber,
  }) async {
    if (products.isEmpty) {
      print('Aucun produit a imprimer.');
      return false;
    }

    if (!await ensureConnection()) {
      print("Impossible de se connecter a l'imprimante");
      return false;
    }

    try {
      final safeStoreName = storeName.trim().isEmpty ? 'POS App' : storeName.trim();
      final safeStoreAddress = storeAddress.trim().isEmpty
          ? 'Adresse non renseignee'
          : storeAddress.trim();
      final safeCashierName = cashierName.trim().isEmpty
          ? 'Caissier'
          : cashierName.trim();

      // Calculs
      double subtotal = products.fold(0, (sum, item) => sum + (item.price * item.quantity));
      double tax = subtotal * 0.18; // TVA 18% pour le Sénégal
      double total = subtotal + tax;
      String currentDate = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
      String transId = transactionId ?? 'T${DateTime.now().millisecondsSinceEpoch}';

      // En-tête du ticket
      _printer!.text(
        safeStoreName,
        styles: PosStyles(
          align: PosAlign.center,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
          bold: true,
        ),
      );

      _printer!.text(
        safeStoreAddress,
        styles: PosStyles(align: PosAlign.center),
      );

      if (phoneNumber != null) {
        _printer!.text(
          'Tel: $phoneNumber',
          styles: PosStyles(align: PosAlign.center),
        );
      }

      _printer!.hr();
      _printer!.feed(1);

      // Informations transaction
      _printer!.text('Date: $currentDate');
      _printer!.text('Transaction: $transId');
      _printer!.text('Caissier: $safeCashierName');
      _printer!.feed(1);
      _printer!.hr();

      // Articles
      _printer!.text(
        'ARTICLES',
        styles: PosStyles(bold: true, align: PosAlign.center),
      );
      _printer!.hr();

      for (Product product in products) {
        // Nom du produit
        _printer!.text(
          product.name,
          styles: PosStyles(bold: true),
        );

        // Quantité et prix
        String line = '${product.quantity} x ${product.price.toStringAsFixed(0)} F';
        String itemTotal = '${(product.price * product.quantity).toStringAsFixed(0)} F';

        _printer!.row([
          PosColumn(text: line, width: 8),
          PosColumn(text: itemTotal, width: 4, styles: PosStyles(align: PosAlign.right)),
        ]);
      }

      _printer!.hr();

      // Totaux
      _printer!.row([
        PosColumn(text: 'Sous-total:', width: 8, styles: PosStyles(bold: true)),
        PosColumn(text: '${subtotal.toStringAsFixed(0)} F CFA', width: 4,
            styles: PosStyles(align: PosAlign.right, bold: true)),
      ]);

      _printer!.row([
        PosColumn(text: 'TVA (18%):', width: 8),
        PosColumn(text: '${tax.toStringAsFixed(0)} F CFA', width: 4,
            styles: PosStyles(align: PosAlign.right)),
      ]);

      _printer!.hr();

      _printer!.row([
        PosColumn(text: 'TOTAL:', width: 8,
            styles: PosStyles(bold: true, height: PosTextSize.size2)),
        PosColumn(text: '${total.toStringAsFixed(0)} F CFA', width: 4,
            styles: PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2)),
      ]);

      // Pied de page
      _printer!.feed(2);
      _printer!.text(
        'Merci pour votre achat!',
        styles: PosStyles(align: PosAlign.center, bold: true),
      );
      _printer!.text(
        'Jerejef! (Merci en wolof)',
        styles: PosStyles(align: PosAlign.center),
      );
      _printer!.text(
        'À bientôt!',
        styles: PosStyles(align: PosAlign.center),
      );

      // QR code de la transaction
      _printer!.feed(1);
      _printer!.qrcode(transId);

      _printer!.feed(3);
      _printer!.cut();

      print('✅ Ticket imprimé avec succès');
      return true;
    } catch (e) {
      print('❌ Erreur impression: $e');
      return false;
    }
  }

  static void disconnect() {
    _printer?.disconnect();
    _isConnected = false;
    print('🔌 Imprimante déconnectée');
  }
}

