// lib/features/printer/screens/printer_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:provider/provider.dart';
import '../controller/printer_controller.dart';
import '../utils/app_logger.dart';
import '../widgets/device_list_widget.dart';
import '../widgets/receipt_form_widget.dart';

class PrinterScreen extends StatefulWidget {
  const PrinterScreen({super.key});

  @override
  State<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends State<PrinterScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-scan on launch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrinterController>().scanDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PrinterController>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          'XPrinter OTG',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          // Connection status chip
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _StatusChip(isConnected: ctrl.isConnected),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages banner
          if (ctrl.errorMessage != null)
            _Banner(
              message: ctrl.errorMessage!,
              color: Colors.red.shade700,
              icon: Icons.error_outline,
              onDismiss: ctrl.clearMessages,
            ),
          if (ctrl.successMessage != null)
            _Banner(
              message: ctrl.successMessage!,
              color: Colors.green.shade700,
              icon: Icons.check_circle_outline,
              onDismiss: ctrl.clearMessages,
            ),

          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section: USB Devices
                  _SectionCard(
                    child: const DeviceListWidget(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final instance = FlutterThermalPrinter.instance;

                      // Start scan
                      await instance.getPrinters(
                        refreshDuration: const Duration(seconds: 3),
                        connectionTypes: [ConnectionType.USB],
                      );

                      // Listen to the stream
                      instance.devicesStream.listen((devices) {
                        AppLogger.log('=== RAW DEVICES: ${devices.length}');
                        for (final d in devices) {
                          AppLogger.log(
                              '  → name: ${d.name}, vendorId: ${d.vendorId}, connected: ${d.isConnected}');
                        }

                        if (devices.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('No devices found')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'Found ${devices.length} device(s): ${devices.map((d) => d.name).toList()}')),
                          );
                        }
                      });
                    },
                    child: const Text('DEBUG: Raw USB List'),
                  ),
                  if (ctrl.isConnected) ...[
                    _SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Quick Actions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: ctrl.isLoading
                                      ? null
                                      : ctrl.printTestPage,
                                  icon:
                                      const Icon(Icons.receipt_long, size: 18),
                                  label: const Text('Test Page'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: ctrl.disconnect,
                                  icon: const Icon(
                                    Icons.usb_off,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Disconnect',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.red),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Section: Receipt form
                  _SectionCard(
                    child: const ReceiptFormWidget(),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showLogsDialog(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.bug_report, color: Colors.white),
      ),
    );
  }

  void _showLogsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Debug Logs'),
        content: SizedBox(
          width: double.maxFinite,
          child: ValueListenableBuilder<List<String>>(
            valueListenable: AppLogger.logsNotifier,
            builder: (context, logs, child) {
              if (logs.isEmpty) {
                return const Text('No logs available.');
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Text(
                      logs[index],
                      style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final allLogs = AppLogger.logsNotifier.value.join('\n');
              Clipboard.setData(ClipboardData(text: allLogs));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Logs copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Copy All'),
          ),
          TextButton(
            onPressed: AppLogger.clear,
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ─── Reusable section card ────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ─── Status chip ──────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final bool isConnected;

  const _StatusChip({required this.isConnected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isConnected
            ? Colors.green.withOpacity(0.2)
            : Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isConnected ? Colors.greenAccent : Colors.white54,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isConnected ? Colors.greenAccent : Colors.white54,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            isConnected ? 'Connected' : 'No Printer',
            style: TextStyle(
              fontSize: 11,
              color: isConnected ? Colors.greenAccent : Colors.white70,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Messages banner ──────────────────────────────────────────────────────────

class _Banner extends StatelessWidget {
  final String message;
  final Color color;
  final IconData icon;
  final VoidCallback onDismiss;

  const _Banner({
    required this.message,
    required this.color,
    required this.icon,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, color: Colors.white, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
