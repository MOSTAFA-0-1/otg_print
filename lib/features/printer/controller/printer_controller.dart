// lib/features/printer/controller/printer_controller.dart

import 'package:flutter/foundation.dart';
import '../model/printer_device_model.dart';
import '../repo/printer_connection_repo.dart';
import '../repo/printer_printing_repo.dart';
import '../utils/app_logger.dart';

enum PrinterStatus { idle, scanning, connecting, connected, printing, error }

class PrinterController extends ChangeNotifier {
  final PrinterConnectionRepo _connectionRepo = PrinterConnectionRepo();
  late final PrinterPrintingRepo _printingRepo = PrinterPrintingRepo(_connectionRepo);

  PrinterStatus _status = PrinterStatus.idle;
  List<PrinterDevice> _devices = [];
  PrinterDevice? _selectedDevice;
  String? _errorMessage;
  String? _successMessage;

  // ─── Getters ──────────────────────────────────────────────────────────────

  PrinterStatus get status => _status;
  List<PrinterDevice> get devices => _devices;
  PrinterDevice? get selectedDevice => _selectedDevice;
  bool get isConnected => _connectionRepo.isConnected;
  bool get isLoading =>
      _status == PrinterStatus.scanning ||
      _status == PrinterStatus.connecting ||
      _status == PrinterStatus.printing;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  // ─── Scan USB devices ─────────────────────────────────────────────────────

  Future<void> scanDevices() async {
    _setStatus(PrinterStatus.scanning);
    _clearMessages();

    try {
      _devices = await _connectionRepo.getUsbDevices();
      _setStatus(PrinterStatus.idle);

      if (_devices.isEmpty) {
        AppLogger.log('Scan found no USB devices.');
        _errorMessage = 'No USB devices found. Check OTG connection.';
        notifyListeners();
      } else {
        AppLogger.log('Scan found ${_devices.length} USB devices.');
      }
    } catch (e) {
      AppLogger.log('Scan failed: $e');
      _setError('Scan failed: $e');
    }
  }

  // ─── Connect ──────────────────────────────────────────────────────────────

  Future<void> connect(PrinterDevice device) async {
    _setStatus(PrinterStatus.connecting);
    _clearMessages();

    try {
      final success = await _connectionRepo.connect(device);
      if (success) {
        AppLogger.log('Controller: successfully connected to ${device.displayName}');
        _selectedDevice = device;
        _setStatus(PrinterStatus.connected);
        _successMessage = 'Connected to ${device.displayName}';
        notifyListeners();
      } else {
        AppLogger.log('Controller: connect returned false for ${device.displayName}');
        _setError('Failed to connect. Check USB permission.');
      }
    } catch (e) {
      AppLogger.log('Controller: connect threw error: $e');
      _setError('Connection error: $e');
    }
  }

  // ─── Disconnect ───────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    await _connectionRepo.disconnect();
    _selectedDevice = null;
    _setStatus(PrinterStatus.idle);
    _successMessage = 'Disconnected';
    notifyListeners();
  }

  // ─── Print receipt ────────────────────────────────────────────────────────

  Future<void> printReceipt(ReceiptData data) async {
    _setStatus(PrinterStatus.printing);
    _clearMessages();

    try {
      await _printingRepo.printReceipt(data);
      _setStatus(PrinterStatus.connected);
      _successMessage = 'Receipt printed successfully!';
      notifyListeners();
    } catch (e) {
      _setError('Print failed: $e');
    }
  }

  // ─── Print test page ─────────────────────────────────────────────────────

  Future<void> printTestPage() async {
    _setStatus(PrinterStatus.printing);
    _clearMessages();

    try {
      await _printingRepo.printTestPage();
      _setStatus(PrinterStatus.connected);
      _successMessage = 'Test page sent!';
      notifyListeners();
    } catch (e) {
      _setError('Test print failed: $e');
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  void _setStatus(PrinterStatus s) {
    _status = s;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    _status = PrinterStatus.error;
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }

  void clearMessages() {
    _clearMessages();
    notifyListeners();
  }
}
