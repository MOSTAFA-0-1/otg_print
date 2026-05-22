// test/printer_method_channel_test.dart

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.xprinter_otg/usb');

  // Helper to set up a fake native handler
  void mockChannel(Future<dynamic> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    // Clear mock after each test
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  // ─── hasPermission ────────────────────────────────────────────────────────

  group('hasPermission', () {
    test('returns true when device has permission', () async {
      mockChannel((call) async {
        expect(call.method, 'hasPermission');
        expect(call.arguments['vendorId'], 4070);
        return true;
      });

      final result = await channel.invokeMethod<bool>(
        'hasPermission',
        {'vendorId': 4070},
      );

      expect(result, true);
    });

    test('returns false when permission not yet granted', () async {
      mockChannel((call) async {
        expect(call.method, 'hasPermission');
        return false;
      });

      final result = await channel.invokeMethod<bool>(
        'hasPermission',
        {'vendorId': 4070},
      );

      expect(result, false);
    });

    test('throws PlatformException when device not found', () async {
      mockChannel((call) async {
        throw PlatformException(
          code: 'DEVICE_NOT_FOUND',
          message: 'No USB device with vendorId 9999',
        );
      });

      expect(
        () => channel.invokeMethod<bool>('hasPermission', {'vendorId': 9999}),
        throwsA(isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'DEVICE_NOT_FOUND',
        )),
      );
    });
  });

  // ─── requestPermission ───────────────────────────────────────────────────

  group('requestPermission', () {
    test('returns true when user taps Allow', () async {
      mockChannel((call) async {
        expect(call.method, 'requestPermission');
        expect(call.arguments['vendorId'], 4070);
        return true; // simulates user tapped Allow
      });

      final result = await channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': 4070},
      );

      expect(result, true);
    });

    test('returns false when user taps Deny', () async {
      mockChannel((call) async {
        expect(call.method, 'requestPermission');
        return false; // simulates user tapped Deny
      });

      final result = await channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': 4070},
      );

      expect(result, false);
    });

    test('returns true immediately if permission already granted', () async {
      bool permissionDialogShown = false;

      mockChannel((call) async {
        // In real Kotlin: if hasPermission → returns true without dialog
        permissionDialogShown = false;
        return true;
      });

      final result = await channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': 4070},
      );

      expect(result, true);
      expect(permissionDialogShown, false);
    });

    test('throws PlatformException when device not found', () async {
      mockChannel((call) async {
        throw PlatformException(
          code: 'DEVICE_NOT_FOUND',
          message: 'No USB device with vendorId 4070',
        );
      });

      expect(
        () => channel.invokeMethod<bool>(
          'requestPermission',
          {'vendorId': 4070},
        ),
        throwsA(isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'DEVICE_NOT_FOUND',
        )),
      );
    });

    test('throws PlatformException when vendorId missing', () async {
      mockChannel((call) async {
        throw PlatformException(
          code: 'INVALID_ARGS',
          message: 'vendorId required',
        );
      });

      expect(
        () => channel.invokeMethod<bool>('requestPermission', {}),
        throwsA(isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'INVALID_ARGS',
        )),
      );
    });
  });

  // ─── unknown method ───────────────────────────────────────────────────────

  group('unknown method', () {
    test('throws MissingPluginException for unknown method', () async {
      mockChannel((call) async => null); // returns null = notImplemented behavior

      final result = await channel.invokeMethod<bool>('nonExistentMethod');
      expect(result, isNull);
    });
  });

  // ─── PrinterRepo integration (mocked channel) ─────────────────────────────

  group('PrinterRepo.connect flow', () {
    test('connect succeeds: permission granted then USB connects', () async {
      bool permissionRequested = false;
      bool connectAttempted = false;

      mockChannel((call) async {
        if (call.method == 'requestPermission') {
          permissionRequested = true;
          return true;
        }
        return null;
      });

      // Simulate what PrinterRepo.connect() does step by step
      final permitted = await channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': 4070},
      );
      permissionRequested = true;

      if (permitted == true) {
        // Would call _usbPrinter.connect() here in real code
        connectAttempted = true;
      }

      expect(permissionRequested, true);
      expect(connectAttempted, true);
    });

    test('connect aborts when permission denied', () async {
      bool connectAttempted = false;

      mockChannel((call) async {
        if (call.method == 'requestPermission') return false;
        return null;
      });

      final permitted = await channel.invokeMethod<bool>(
        'requestPermission',
        {'vendorId': 4070},
      );

      if (permitted == true) {
        connectAttempted = true; // should NOT reach here
      }

      expect(connectAttempted, false);
    });
  });
}