package com.example.flutter_application_1


import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.xprinter_otg/usb"
    private val ACTION_USB_PERMISSION = "com.example.xprinter_otg.USB_PERMISSION"

    private lateinit var usbManager: UsbManager
    private var pendingResult: MethodChannel.Result? = null

    // BroadcastReceiver: fires after user taps Allow/Deny on the USB dialog
    private val usbPermissionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (ACTION_USB_PERMISSION == intent.action) {
                synchronized(this) {
                    val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                    pendingResult?.success(granted)
                    pendingResult = null
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        usbManager = getSystemService(Context.USB_SERVICE) as UsbManager

        // Register receiver for USB permission result
        val filter = IntentFilter(ACTION_USB_PERMISSION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(usbPermissionReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(usbPermissionReceiver, filter)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // Check if we already have permission for a device
                    "hasPermission" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: run {
                            result.error("INVALID_ARGS", "vendorId required", null)
                            return@setMethodCallHandler
                        }
                        val device = findDevice(vendorId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "No USB device with vendorId $vendorId", null)
                        } else {
                            result.success(usbManager.hasPermission(device))
                        }
                    }

                    // Show the Android USB permission dialog
                    "requestPermission" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: run {
                            result.error("INVALID_ARGS", "vendorId required", null)
                            return@setMethodCallHandler
                        }
                        val device = findDevice(vendorId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "No USB device with vendorId $vendorId", null)
                            return@setMethodCallHandler
                        }
                        if (usbManager.hasPermission(device)) {
                            result.success(true) // Already granted
                            return@setMethodCallHandler
                        }
                        // Store result — will be resolved in BroadcastReceiver
                        pendingResult = result
                        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
                        else
                            PendingIntent.FLAG_UPDATE_CURRENT
                        val permissionIntent = PendingIntent.getBroadcast(
                            this, 0, Intent(ACTION_USB_PERMISSION), flags
                        )
                        usbManager.requestPermission(device, permissionIntent)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun findDevice(vendorId: Int): UsbDevice? {
        return usbManager.deviceList.values.firstOrNull { it.vendorId == vendorId }
    }

    override fun onDestroy() {
        super.onDestroy()
        unregisterReceiver(usbPermissionReceiver)
    }
}