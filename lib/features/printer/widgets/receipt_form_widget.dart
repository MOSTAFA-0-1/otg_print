// lib/features/printer/widgets/receipt_form_widget.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controller/printer_controller.dart';
import '../model/printer_device_model.dart';

class ReceiptFormWidget extends StatefulWidget {
  const ReceiptFormWidget({super.key});

  @override
  State<ReceiptFormWidget> createState() => _ReceiptFormWidgetState();
}

class _ReceiptFormWidgetState extends State<ReceiptFormWidget> {
  final _shopNameCtrl = TextEditingController(text: 'My Beauty Center');
  final _shopPhoneCtrl = TextEditingController(text: '01234567890');
  final _noteCtrl = TextEditingController(text: 'Thank you for visiting!');
  final _discountCtrl = TextEditingController(text: '0');

  final List<_ItemRow> _items = [
    _ItemRow(name: 'Haircut', qty: 1, price: 150),
    _ItemRow(name: 'Hair Color', qty: 1, price: 300),
    _ItemRow(name: 'Nails', qty: 2, price: 80),
  ];

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _shopPhoneCtrl.dispose();
    _noteCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add(_ItemRow(name: 'Service', qty: 1, price: 100));
    });
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
  }

  void _print(BuildContext context) {
    final ctrl = context.read<PrinterController>();
    final data = ReceiptData(
      shopName: _shopNameCtrl.text.trim().isEmpty ? 'Shop' : _shopNameCtrl.text.trim(),
      shopPhone: _shopPhoneCtrl.text.trim().isEmpty ? null : _shopPhoneCtrl.text.trim(),
      items: _items
          .map((i) => ReceiptItem(name: i.name, qty: i.qty, price: i.price))
          .toList(),
      discount: double.tryParse(_discountCtrl.text) ?? 0,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    ctrl.printReceipt(data);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PrinterController>();
    final isPrinting = ctrl.status == PrinterStatus.printing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shop info
        const Text(
          'Receipt Details',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _TextField(
                controller: _shopNameCtrl,
                label: 'Shop Name',
                icon: Icons.store,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _TextField(
                controller: _shopPhoneCtrl,
                label: 'Phone',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Items section
        Row(
          children: [
            const Text(
              'Items',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Item'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ..._items.asMap().entries.map(
          (entry) => _ItemTile(
            key: ValueKey(entry.key),
            row: entry.value,
            index: entry.key,
            onRemove: _items.length > 1 ? () => _removeItem(entry.key) : null,
            onChanged: () => setState(() {}),
          ),
        ),

        const SizedBox(height: 12),

        // Discount & note
        Row(
          children: [
            SizedBox(
              width: 120,
              child: _TextField(
                controller: _discountCtrl,
                label: 'Discount',
                icon: Icons.discount,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TextField(
                controller: _noteCtrl,
                label: 'Footer Note',
                icon: Icons.note,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Total preview
        _TotalPreview(items: _items, discount: double.tryParse(_discountCtrl.text) ?? 0),
        const SizedBox(height: 16),

        // Print button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: (ctrl.isConnected && !isPrinting) ? () => _print(context) : null,
            icon: isPrinting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.print),
            label: Text(
              isPrinting ? 'Printing...' : 'Print Receipt',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),

        if (!ctrl.isConnected)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Connect to a printer first',
              style: TextStyle(color: Colors.orange.shade700, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

// ─── Item row model ───────────────────────────────────────────────────────────

class _ItemRow {
  String name;
  int qty;
  double price;

  _ItemRow({required this.name, required this.qty, required this.price});

  double get total => qty * price;
}

// ─── Item tile ────────────────────────────────────────────────────────────────

class _ItemTile extends StatefulWidget {
  final _ItemRow row;
  final int index;
  final VoidCallback? onRemove;
  final VoidCallback onChanged;

  const _ItemTile({
    super.key,
    required this.row,
    required this.index,
    required this.onRemove,
    required this.onChanged,
  });

  @override
  State<_ItemTile> createState() => _ItemTileState();
}

class _ItemTileState extends State<_ItemTile> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _priceCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.row.name);
    _qtyCtrl = TextEditingController(text: widget.row.qty.toString());
    _priceCtrl = TextEditingController(text: widget.row.price.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  void _update() {
    widget.row.name = _nameCtrl.text;
    widget.row.qty = int.tryParse(_qtyCtrl.text) ?? 1;
    widget.row.price = double.tryParse(_priceCtrl.text) ?? 0;
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: TextField(
                controller: _nameCtrl,
                onChanged: (_) => _update(),
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            SizedBox(
              width: 40,
              child: TextField(
                controller: _qtyCtrl,
                onChanged: (_) => _update(),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'Qty',
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            SizedBox(
              width: 60,
              child: TextField(
                controller: _priceCtrl,
                onChanged: (_) => _update(),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'Price',
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: widget.onRemove,
              icon: Icon(
                Icons.close,
                size: 18,
                color: widget.onRemove != null ? Colors.red : Colors.grey,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Total preview ────────────────────────────────────────────────────────────

class _TotalPreview extends StatelessWidget {
  final List<_ItemRow> items;
  final double discount;

  const _TotalPreview({required this.items, required this.discount});

  @override
  Widget build(BuildContext context) {
    final subtotal = items.fold<double>(0, (s, i) => s + i.total);
    final total = subtotal - discount;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          _TotalRow('Subtotal', subtotal),
          if (discount > 0) _TotalRow('Discount', -discount, isRed: true),
          const Divider(height: 12),
          _TotalRow('TOTAL', total, isBold: true, isLarge: true),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isBold;
  final bool isLarge;
  final bool isRed;

  const _TotalRow(
    this.label,
    this.amount, {
    this.isBold = false,
    this.isLarge = false,
    this.isRed = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontSize: isLarge ? 18 : 14,
      color: isRed ? Colors.red : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(amount.toStringAsFixed(2), style: style),
        ],
      ),
    );
  }
}

// ─── Reusable text field ──────────────────────────────────────────────────────

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;

  const _TextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        isDense: true,
      ),
    );
  }
}
