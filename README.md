# XPrinter OTG — Flutter App

A clean Flutter app for printing to **XPrinter thermal printers via USB OTG** on Android.

## Features

- 🔌 Scan & connect to USB printers via OTG
- 🖨️ Print ESC/POS receipts (text, tables, cut)
- 🧾 Live receipt builder with editable items
- 🔍 Test page for quick connection check
- 📱 Auto USB permission prompt on plug-in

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
Or the app's scan screen will show VID/PID for each detected device.

Update `android/app/src/main/res/xml/device_filter.xml` if your VID is not listed:
```xml
<usb-device vendor-id="YOUR_DECIMAL_VID" />
```

Common XPrinter VIDs:
| Hex    | Decimal | Models              |
|--------|---------|---------------------|
| 0x0FE6 | 4070    | XP-80, XP-58, XP-N160 |
| 0x1504 | 5380    | Some newer models   |

### 4. Run on device
```bash
flutter run
```

---

## Architecture

```
lib/
└── features/
    └── printer/
        ├── model/   printer_device_model.dart   # Data models
        ├── repo/    printer_connection_repo.dart # USB & Connection logic
                     printer_printing_repo.dart   # ESC/POS Printing logic
        ├── controller/ printer_controller.dart  # ChangeNotifier state
        ├── screens/ printer_screen.dart         # Main screen
        └── widgets/
            ├── device_list_widget.dart          # USB device scanner UI
            └── receipt_form_widget.dart         # Receipt builder UI
```

---

## Packages Used

| Package | Purpose |
|---|---|
| `flutter_usb_printer` | USB OTG communication on Android |
| `esc_pos_utils_plus` | ESC/POS command generation |
| `provider` | State management |
| `intl` | Date formatting |

---

## Printing Arabic Text

ESC/POS has no native Arabic support. For Arabic receipts, render the receipt widget
to an image using the `screenshot` package, then print via `generator.image()`:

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
| No devices found | Check OTG cable; try unplugging/replugging |
| Permission denied | Tap "Allow" on Android USB permission dialog |
| Connects but nothing prints | Verify paper size is PaperSize.mm80 (or mm58) |
| App crashes on plug-in | Ensure `device_filter.xml` has your printer's VID |
| Arabic garbled | Use image-based printing (see above) |
