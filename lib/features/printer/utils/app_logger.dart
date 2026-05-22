import 'package:flutter/foundation.dart';

class AppLogger {
  static final ValueNotifier<List<String>> logsNotifier = ValueNotifier([]);

  static void log(String message) {
    debugPrint(message);
    final timestamp = DateTime.now().toIso8601String().split('T').last.substring(0, 8);
    final logMessage = '[$timestamp] $message';
    logsNotifier.value = [...logsNotifier.value, logMessage];
  }

  static void clear() {
    logsNotifier.value = [];
  }
}
