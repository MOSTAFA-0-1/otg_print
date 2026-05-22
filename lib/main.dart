// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/printer/controller/printer_controller.dart';
import 'features/printer/screens/printer_screen.dart';

void main() {
  runApp(const XPrinterApp());
}

class XPrinterApp extends StatelessWidget {
  const XPrinterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PrinterController(),
      child: MaterialApp(
        title: 'XPrinter OTG',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6C3483), // Purple - fits beauty center
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: Colors.grey.shade200),
            ),
          ),
        ),
        home: const PrinterScreen(),
      ),
    );
  }
}
