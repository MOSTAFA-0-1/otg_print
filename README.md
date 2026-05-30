# XPrinter OTG — Flutter App

A clean Flutter app for printing to **XPrinter thermal printers via USB OTG** on Android.

## Features

- 🔌 Scan & connect to USB printers via OTG
- 🖨️ Print ESC/POS receipts (text, tables, cut)
- 🧾 Live receipt builder with editable items
- 🔍 Test page for quick connection check
- 📱 Auto USB permission prompt on plug-in

---

## How It Works — Full Flow

```
User plugs printer via OTG cable
         │
         ▼
Android fires USB_DEVICE_ATTACHED
         │  (vendorId matches device_filter.xml?)
         ├── YES → OS auto-shows "Allow app to access USB?" dialog
         └── NO  → Silent, no dialog
         │
         ▼
Widget calls PrinterConnectionRepo.connect(device)
         │
         ▼
requestUsbPermission(vendorId)   ◄──────────────────────┐
         │                                               │
         │  MethodChannel → "requestPermission"          │
         ▼                                               │
MainActivity.kt checks hasPermission()                  │
         ├── Already granted → result.success(true) ─────┘
         └── Not granted → usbManager.requestPermission()
                    │  (shows OS dialog)
                    ▼
         User taps Allow / Deny
                    │
                    ▼
         usbPermissionReceiver.onReceive()
         pendingResult?.success(granted)
                    │
                    ▼
         connect() → _printerPlugin.connect()
                    │
                    ▼
         _isConnected = true — Ready to print 🖨️
```

---

## Setup

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Minimum Android SDK

Set `minSdk = 21` in `android/app/build.gradle` (already done).

### 3. Find your XPrinter's Vendor ID

Connect via OTG and run:

```bash
adb shell lsusb
```

Or use the app's scan screen — it shows VID/PID for each detected device.

---

## Android Configuration

### Slide 1 — `AndroidManifest.xml`

Three things are required in your manifest:

```xml
<!-- Tells the Play Store this app REQUIRES a USB host port (OTG cable).
     Devices without USB host support won't see the app. -->
<uses-feature android:name="android.hardware.usb.host" />

<!-- Grants the app the right to enumerate and communicate
     with USB devices connected through an OTG adapter. -->
<uses-permission android:name="android.hardware.usb.host" />

<!-- AUTO-PROMPT: when the user plugs in a USB device whose vendor ID
     matches device_filter.xml, Android instantly shows the
     "Allow [app] to access this USB device?" dialog — no code needed. -->
<intent-filter>
    <action android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED" />
</intent-filter>

<!-- Links to the XML whitelist of printer vendor IDs.
     Only devices in that list trigger the auto-prompt above. -->
<meta-data
    android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED"
    android:resource="@xml/device_filter" />
```

> **Note:** The `@xml/device_filter` reference links to a whitelist of vendor IDs — only printers in that list trigger the auto-prompt on plug-in.

---

### Slide 2 — `res/xml/device_filter.xml`

One `<usb-device>` entry per printer model you want to support. Values must be in **decimal**, not hex.

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <usb-device vendor-id="4070" />   <!-- 0x0FE6 → XP-58, XP-80, XP-N160 -->
    <usb-device vendor-id="5380" />   <!-- 0x1504 → Some newer models -->
    <usb-device vendor-id="1155" />   <!-- 0x0483 → STM32 USB internals -->
    <usb-device vendor-id="1208" />   <!-- 0x04B8 → Epson-compatible -->
</resources>
```

**Common XPrinter Vendor IDs:**

| Hex    | Decimal | Models                    |
|--------|---------|---------------------------|
| 0x0FE6 | 4070    | XP-80, XP-58, XP-N160    |
| 0x1504 | 5380    | Some newer XPrinter models |
| 0x0483 | 1155    | STM32 USB internals        |
| 0x04B8 | 1208    | Epson-compatible models    |

> If your printer isn't being detected, run `adb shell lsusb` with the printer connected to find its exact vendorId, then add it here.

---

### Slide 3 — `MainActivity.kt` (Kotlin Bridge)

Flutter has no direct access to Android's `UsbManager` API. `MainActivity.kt` is the **MethodChannel bridge** that exposes two native methods to Dart.

**Channel name** (must match exactly on both sides):
```
com.example.xprinter_otg/usb
```

**Exposed methods:**

| Method | Description |
|---|---|
| `hasPermission` | Silent check — returns true/false, shows no dialog |
| `requestPermission` | Shows the OS dialog if not yet granted, returns true/false after user taps |

**How it works step by step:**

**A. Register BroadcastReceiver** in `configureFlutterEngine()`:
```kotlin
val filter = IntentFilter(ACTION_USB_PERMISSION)
// Android 13+ requires RECEIVER_NOT_EXPORTED
if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
    registerReceiver(usbPermissionReceiver, filter, RECEIVER_NOT_EXPORTED)
} else {
    registerReceiver(usbPermissionReceiver, filter)
}
```

**B. Expose methods** via MethodChannel — `hasPermission` checks silently, `requestPermission` shows the OS dialog.

**C. Park `pendingResult`** while waiting for the user to tap Allow/Deny. The BroadcastReceiver resolves it:
```kotlin
override fun onReceive(context: Context, intent: Intent) {
    val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
    pendingResult?.success(granted)  // resolves the Dart Future
    pendingResult = null
}
```

**D. Unregister** the receiver in `onDestroy()` to prevent memory leaks.

> **Known plugin bug:** `connect()` always returns `false` for USB on Android. We ignore the return value and force `_isConnected = true` after a successful permission grant.

---

### Slide 4 — `PrinterConnectionRepo.dart` (Flutter Side)

The Dart-side repo exposes a clean API that the UI calls without knowing any native details.

**`getUsbDevices()`** — scans for connected USB printers:
```dart
Future<List<PrinterDevice>> getUsbDevices() async {
  await _printerPlugin.getPrinters(connectionTypes: [ConnectionType.USB]);
  final printers = await _printerPlugin.devicesStream.first
      .timeout(const Duration(seconds: 2), onTimeout: () => []);
  // handles both decimal and 0x-prefixed hex vendorIds
  return printers.map((p) => PrinterDevice.fromPrinter(p)).toList();
}
```

**`requestUsbPermission(vendorId)`** — calls native via the channel:
```dart
Future<bool> requestUsbPermission(int vendorId) async {
  final granted = await _channel.invokeMethod<bool>(
    'requestPermission',
    {'vendorId': vendorId},
  );
  return granted ?? false;
}
```

**`connect(device)`** — full flow in one call:
```dart
Future<bool> connect(PrinterDevice device) async {
  final permitted = await requestUsbPermission(device.vendorId);
  if (!permitted) throw Exception('USB permission denied by user');

  await _printerPlugin.connect(device.originalPrinter!);
  _isConnected = true;   // plugin bug: ignore return value
  _connectedDevice = device;
  return true;
}
```

---

## Architecture

```
lib/
└── features/
    └── printer/
        ├── model/
        │   └── printer_device_model.dart       # Data models
        ├── repo/
        │   ├── printer_connection_repo.dart     # USB & connection logic
        │   └── printer_printing_repo.dart       # ESC/POS printing logic
        ├── controller/
        │   └── printer_controller.dart          # ChangeNotifier state
        ├── screens/
        │   └── printer_screen.dart              # Main screen
        └── widgets/
            ├── device_list_widget.dart          # USB device scanner UI
            └── receipt_form_widget.dart         # Receipt builder UI
```

---

## Packages Used

| Package | Purpose |
|---|---|
| `flutter_thermal_printer` | USB OTG communication on Android |
| `esc_pos_utils_plus` | ESC/POS command generation |
| `provider` | State management |
| `intl` | Date formatting |

---

## Printing Arabic Text

ESC/POS has no native Arabic support. For Arabic receipts, render the receipt widget to an image first using the `screenshot` package, then print via `generator.image()`:

```dart
// Capture widget as image
final imageBytes = await screenshotController.capture();
final img = decodeImage(imageBytes!);
bytes += generator.image(img!);
```

---

## Troubleshooting

| Issue | Fix |
|---|---|
| No devices found | Check OTG cable; try unplugging / replugging |
| Permission denied | Tap "Allow" on the Android USB permission dialog |
| Connects but nothing prints | Verify paper size matches your printer (`mm80` or `mm58`) |
| App crashes on plug-in | Ensure `device_filter.xml` includes your printer's VID |
| Arabic text garbled | Use image-based printing (see above) |
| `connect()` returns false | Expected — this is a known plugin bug on Android USB; ignore it |
