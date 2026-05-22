// lib/features/printer/repo/printer_printing_repo.dart

import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:intl/intl.dart';
import '../model/printer_device_model.dart';
import 'printer_connection_repo.dart';

class PrinterPrintingRepo {
  final PrinterConnectionRepo _connectionRepo;
  final _printerPlugin = FlutterThermalPrinter.instance;

  PrinterPrintingRepo(this._connectionRepo);

  // ─── Print receipt ────────────────────────────────────────────────────────

  Future<void> printReceipt(ReceiptData data) async {
    if (!_connectionRepo.isConnected) throw Exception('Printer not connected');

    final bytes = await _buildReceiptBytes(data);
    await _sendBytes(bytes);
  }

  // ─── Print test page ─────────────────────────────────────────────────────

  Future<void> printTestPage() async {
    if (!_connectionRepo.isConnected) throw Exception('Printer not connected');

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];

    bytes += generator.text(
      '=== TEST PAGE ===',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.feed(1);
    bytes += generator.text('XPrinter OTG Test');
    bytes += generator.text('Connection: OK');
    bytes += generator.text(
      DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
    );
    bytes += generator.feed(1);
    bytes += generator.text('Normal text');
    bytes += generator.text(
      'Bold text',
      styles: const PosStyles(bold: true),
    );
    bytes += generator.text(
      'Double size',
      styles: const PosStyles(
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.feed(1);
    bytes += generator.hr();
    bytes += generator.text(
      'Print OK!',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.feed(3);
    bytes += generator.cut();

    await _sendBytes(bytes);
  }

  // ─── Build ESC/POS bytes ─────────────────────────────────────────────────

  Future<List<int>> _buildReceiptBytes(ReceiptData data) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];

    // Header
    bytes += generator.text(
      data.shopName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    if (data.shopPhone != null) {
      bytes += generator.text(
        'Tel: ${data.shopPhone}',
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    bytes += generator.hr();
    bytes += generator.text(
      'Date: ${DateFormat('dd/MM/yyyy  HH:mm').format(data.date)}',
    );
    bytes += generator.hr();

    // Column headers
    bytes += generator.row([
      PosColumn(
        text: 'Item',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: 'Qty',
        width: 2,
        styles: const PosStyles(bold: true, align: PosAlign.center),
      ),
      PosColumn(
        text: 'Total',
        width: 4,
        styles: const PosStyles(bold: true, align: PosAlign.right),
      ),
    ]);
    bytes += generator.hr();

    // Items
    for (final item in data.items) {
      bytes += generator.row([
        PosColumn(text: item.name, width: 6),
        PosColumn(
          text: '${item.qty}x${item.price.toStringAsFixed(0)}',
          width: 2,
          styles: const PosStyles(align: PosAlign.center),
        ),
        PosColumn(
          text: item.total.toStringAsFixed(2),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();

    // Subtotal
    bytes += generator.row([
      PosColumn(text: 'Subtotal', width: 6),
      PosColumn(
        text: data.subtotal.toStringAsFixed(2),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    // Discount
    if (data.discount > 0) {
      bytes += generator.row([
        PosColumn(text: 'Discount', width: 6),
        PosColumn(
          text: '-${data.discount.toStringAsFixed(2)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();

    // Total
    bytes += generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ),
      PosColumn(
        text: data.total.toStringAsFixed(2),
        width: 6,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ),
    ]);

    bytes += generator.hr();

    // Note / footer
    if (data.note != null && data.note!.isNotEmpty) {
      bytes += generator.feed(1);
      bytes += generator.text(
        data.note!,
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    bytes += generator.feed(1);
    bytes += generator.text(
      'Thank you!',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.feed(3);
    bytes += generator.cut();

    return bytes;
  }

  // ─── Send raw bytes to printer ────────────────────────────────────────────

  Future<void> _sendBytes(List<int> bytes) async {
    final connectedDevice = _connectionRepo.connectedDevice;
    if (connectedDevice?.originalPrinter == null) return;
    await _printerPlugin.printData(connectedDevice!.originalPrinter!, bytes);
  }
}
