// lib/features/printer/widgets/device_list_widget.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controller/printer_controller.dart';
import '../model/printer_device_model.dart';

class DeviceListWidget extends StatelessWidget {
  const DeviceListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PrinterController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          children: [
            const Text(
              'USB Devices',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: ctrl.isLoading ? null : ctrl.scanDevices,
              icon: ctrl.status == PrinterStatus.scanning
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: const Text('Scan'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Device list
        if (ctrl.devices.isEmpty)
          _EmptyState(isScanning: ctrl.status == PrinterStatus.scanning)
        else
          ...ctrl.devices.map(
            (d) => _DeviceTile(
              device: d,
              isConnected:
                  ctrl.isConnected && ctrl.selectedDevice?.vendorId == d.vendorId,
              isConnecting: ctrl.status == PrinterStatus.connecting,
              onTap: () {
                if (ctrl.isConnected &&
                    ctrl.selectedDevice?.vendorId == d.vendorId) {
                  ctrl.disconnect();
                } else {
                  ctrl.connect(d);
                }
              },
            ),
          ),
      ],
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final PrinterDevice device;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback onTap;

  const _DeviceTile({
    required this.device,
    required this.isConnected,
    required this.isConnecting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isConnected ? Colors.green : Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isConnected
            ? const BorderSide(color: Colors.green, width: 1.5)
            : BorderSide.none,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(Icons.usb, color: color),
        ),
        title: Text(
          device.displayName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'VID: ${device.vendorIdHex}  PID: ${device.productIdHex}',
          style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
        ),
        trailing: isConnecting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isConnected ? Colors.red.shade50 : null,
                  foregroundColor: isConnected ? Colors.red : null,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(80, 32),
                ),
                child: Text(isConnected ? 'Disconnect' : 'Connect'),
              ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isScanning;

  const _EmptyState({required this.isScanning});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(
            isScanning ? Icons.search : Icons.usb_off,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 8),
          Text(
            isScanning ? 'Scanning...' : 'No USB devices found',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          if (!isScanning)
            Text(
              'Connect your XPrinter via OTG cable and tap Scan',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
        ],
      ),
    );
  }
}
