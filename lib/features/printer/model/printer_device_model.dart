// lib/features/printer/model/printer_device_model.dart

import 'package:flutter_thermal_printer/utils/printer.dart';

class PrinterDevice {
  final String name;
  final int vendorId;
  final int productId;
  final String? manufacturer;
  final String? serialNumber;
  final Printer? originalPrinter;

  const PrinterDevice({
    required this.name,
    required this.vendorId,
    required this.productId,
    this.manufacturer,
    this.serialNumber,
    this.originalPrinter,
  });

  String get displayName =>
      name.isNotEmpty ? name : 'USB Printer ($vendorIdHex:$productIdHex)';

  String get vendorIdHex => '0x${vendorId.toRadixString(16).toUpperCase().padLeft(4, '0')}';
  String get productIdHex => '0x${productId.toRadixString(16).toUpperCase().padLeft(4, '0')}';

  @override
  String toString() => 'PrinterDevice($displayName, VID:$vendorIdHex, PID:$productIdHex)';
}


// Receipt data model
class ReceiptItem {
  final String name;
  final int qty;
  final double price;

  const ReceiptItem({
    required this.name,
    required this.qty,
    required this.price,
  });

  double get total => qty * price;
}

class ReceiptData {
  final String shopName;
  final String? shopPhone;
  final List<ReceiptItem> items;
  final double discount;
  final String? note;
  final DateTime date;

  ReceiptData({
    required this.shopName,
    this.shopPhone,
    required this.items,
    this.discount = 0,
    this.note,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  double get subtotal => items.fold(0, (sum, i) => sum + i.total);
  double get total => subtotal - discount;
}
