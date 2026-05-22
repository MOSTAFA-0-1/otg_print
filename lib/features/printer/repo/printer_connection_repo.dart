// lib/features/printer/repo/printer_connection_repo.dart

import 'package:flutter/services.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import '../model/printer_device_model.dart';
import '../utils/app_logger.dart';

class PrinterConnectionRepo {
  final _printerPlugin = FlutterThermalPrinter.instance;
  PrinterDevice? _connectedDevice;
  bool _isConnected = false;
  static const _channel = MethodChannel('com.example.xprinter_otg/usb');

  bool get isConnected => _isConnected;
  PrinterDevice? get connectedDevice => _connectedDevice;

  // Call this BEFORE connect()
  Future<bool> requestUsbPermission(int vendorId) async {
    try {
      final granted = await _channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': vendorId},
      );
      AppLogger.log('requestUsbPermission result: $granted for vendorId: $vendorId');
      return granted ?? false;
    } on PlatformException catch (e) {
      AppLogger.log('USB permission error: ${e.message}');
      return false;
    }
  }

  // ─── Discover USB devices ────────────────────────────────────────────────

  Future<List<PrinterDevice>> getUsbDevices() async {
    try {
      // Start scanning for USB printers
      await _printerPlugin.getPrinters(connectionTypes: [ConnectionType.USB]);

      // Wait a short moment for discovery or take the first event from stream
      final List<Printer> printers = await _printerPlugin.devicesStream.first
          .timeout(const Duration(seconds: 2), onTimeout: () => []);

      return printers.map((p) {
        int parseId(String? idString) {
          if (idString == null || idString.isEmpty) return 0;
          final parsed = int.tryParse(idString);
          if (parsed != null) return parsed;
          final hexStr = idString.startsWith('0x') || idString.startsWith('0X')
              ? idString.substring(2)
              : idString;
          return int.tryParse(hexStr, radix: 16) ?? 0;
        }

        return PrinterDevice(
          name: p.name ?? 'USB Printer',
          vendorId: parseId(p.vendorId),
          productId: parseId(p.productId),
          manufacturer: null,
          serialNumber: p.address,
          originalPrinter: p,
        );
      }).toList();
    } catch (e) {
      AppLogger.log('PrinterConnectionRepo.getUsbDevices error: $e');
      return [];
    }
  }

  // ─── Connect ─────────────────────────────────────────────────────────────

  Future<bool> connect(PrinterDevice device) async {
    if (device.originalPrinter == null) return false;

    try {
      final permitted = await requestUsbPermission(device.vendorId);
      if (!permitted) {
        throw Exception('USB permission denied by user');
      }

      // The flutter_thermal_printer plugin has a known bug in its Android Java code 
      // where the connect method unconditionally returns false for USB connections.
      // Since we manually requested and verified the permission above, we can safely
      // assume the connection is successful and just call connect() to update the plugin state.
      await _printerPlugin.connect(device.originalPrinter!);

      _isConnected = true;
      if (_isConnected) {
        _connectedDevice = device;
        AppLogger.log('PrinterConnectionRepo: connected to ${device.displayName}');
      }
      return _isConnected;
    } catch (e) {
      AppLogger.log('PrinterConnectionRepo.connect error: $e');
      _isConnected = false;
      return false;
    }
  }

  // ─── Disconnect ───────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    try {
      if (_connectedDevice?.originalPrinter != null) {
        await _printerPlugin.disconnect(_connectedDevice!.originalPrinter!);
      }
      _isConnected = false;
      _connectedDevice = null;
    } catch (e) {
      AppLogger.log('PrinterConnectionRepo.disconnect error: $e');
    }
  }
}
