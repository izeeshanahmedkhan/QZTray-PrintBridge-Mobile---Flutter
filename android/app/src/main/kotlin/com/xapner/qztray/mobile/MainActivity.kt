package com.xapner.qztray.mobile

import android.content.Context
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PageRange
import android.print.PrintManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap

class MainActivity: FlutterActivity() {
    private val SERIAL_CHANNEL = "com.xapner.qztray.mobile/serial"
    private val USB_CHANNEL = "com.xapner.qztray.mobile/usb"
    private val HID_CHANNEL = "com.xapner.qztray.mobile/hid"
    private val RAW_PRINT_CHANNEL = "com.xapner.qztray.mobile/rawprint"
    
    // USB device management
    private val usbManager: UsbManager by lazy {
        getSystemService(Context.USB_SERVICE) as UsbManager
    }
    private val claimedUsbDevices = ConcurrentHashMap<String, UsbDevice>()
    private val claimedHidDevices = ConcurrentHashMap<String, UsbDevice>()
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Serial port channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SERIAL_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "findPorts" -> {
                    // TODO: Implement serial port discovery
                    result.success(emptyList<Map<String, String>>())
                }
                "openPort" -> {
                    // TODO: Implement serial port opening
                    result.error("NOT_IMPLEMENTED", "Serial port opening not yet implemented", null)
                }
                "sendData" -> {
                    // TODO: Implement serial data sending
                    result.error("NOT_IMPLEMENTED", "Serial data sending not yet implemented", null)
                }
                "closePort" -> {
                    // TODO: Implement serial port closing
                    result.error("NOT_IMPLEMENTED", "Serial port closing not yet implemented", null)
                }
                "isPortOpen" -> {
                    // TODO: Implement port status check
                    result.success(false)
                }
                else -> result.notImplemented()
            }
        }
        
        // USB channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, USB_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "listDevices" -> {
                        val devicesList = mutableListOf<Map<String, Any>>()
                        val deviceList = usbManager.deviceList
                        
                        for (device in deviceList.values) {
                            devicesList.add(mapOf(
                                "vendorId" to device.vendorId,
                                "productId" to device.productId,
                                "manufacturer" to (device.manufacturerName ?: ""),
                                "product" to (device.productName ?: ""),
                                "serialNumber" to (device.serialNumber ?: "")
                            ))
                        }
                        
                        result.success(devicesList)
                    }
                    "listInterfaces" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        
                        val device = findUsbDevice(vendorId, productId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "USB device not found", null)
                            return@setMethodCallHandler
                        }
                        
                        val interfacesList = mutableListOf<Map<String, Any>>()
                        for (i in 0 until device.interfaceCount) {
                            val usbInterface = device.getInterface(i)
                            interfacesList.add(mapOf(
                                "id" to usbInterface.id,
                                "interfaceClass" to usbInterface.interfaceClass,
                                "interfaceSubclass" to usbInterface.interfaceSubclass
                            ))
                        }
                        
                        result.success(interfacesList)
                    }
                    "listEndpoints" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val interfaceId = call.argument<Int>("interfaceId") ?: -1
                        
                        val device = findUsbDevice(vendorId, productId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "USB device not found", null)
                            return@setMethodCallHandler
                        }
                        
                        // Validate interface ID
                        if (interfaceId < 0 || interfaceId >= device.interfaceCount) {
                            result.error("INVALID_INTERFACE", "Invalid interface ID: $interfaceId", null)
                            return@setMethodCallHandler
                        }
                        
                        val usbInterface = device.getInterface(interfaceId)
                        val endpointsList = mutableListOf<Map<String, Any>>()
                        
                        for (i in 0 until usbInterface.endpointCount) {
                            val endpoint = usbInterface.getEndpoint(i)
                            endpointsList.add(mapOf(
                                "address" to endpoint.address,
                                "direction" to endpoint.direction,
                                "type" to endpoint.type,
                                "maxPacketSize" to endpoint.maxPacketSize,
                                // interval is meaningful for interrupt endpoints; include for API parity
                                "interval" to endpoint.interval
                            ))
                        }
                        
                        result.success(endpointsList)
                    }
                    "claimDevice" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val interfaceId = call.argument<Int>("interfaceId") ?: -1
                        
                        val device = findUsbDevice(vendorId, productId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "USB device not found", null)
                            return@setMethodCallHandler
                        }
                        
                        // Validate interface ID
                        if (interfaceId < 0 || interfaceId >= device.interfaceCount) {
                            result.error("INVALID_INTERFACE", "Invalid interface ID: $interfaceId", null)
                            return@setMethodCallHandler
                        }
                        
                        val deviceKey = "$vendorId:$productId"
                        
                        // Check if already claimed
                        if (claimedUsbDevices.containsKey(deviceKey)) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        
                        // For Android, USB device claiming requires permission and proper setup
                        // This is a simplified implementation - in production, you'd need permission handling
                        try {
                            val usbInterface = device.getInterface(interfaceId)
                            if (usbManager.hasPermission(device)) {
                                // Device already has permission, we can work with it
                                // Note: Actual claiming would require opening UsbDeviceConnection
                                claimedUsbDevices[deviceKey] = device
                                result.success(true)
                            } else {
                                result.error("PERMISSION_DENIED", "USB device permission not granted", null)
                            }
                        } catch (e: Exception) {
                            result.error("CLAIM_ERROR", "Failed to claim USB device: ${e.message}", null)
                        }
                    }
                    "isClaimed" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val deviceKey = "$vendorId:$productId"
                        result.success(claimedUsbDevices.containsKey(deviceKey))
                    }
                    "sendData" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val endpointAddress = call.argument<Int>("endpointAddress") ?: -1
                        val dataList = call.argument<List<Int>>("data") ?: emptyList()
                        val data = ByteArray(dataList.size) { i -> (dataList[i] and 0xFF).toByte() }
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedUsbDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "USB device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement actual USB bulk transfer
                        // This requires UsbDeviceConnection which needs proper permission handling
                        result.error("NOT_IMPLEMENTED", "USB data sending requires UsbDeviceConnection implementation", null)
                    }
                    "readData" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val endpointAddress = call.argument<Int>("endpointAddress") ?: -1
                        val length = call.argument<Int>("length") ?: 64
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedUsbDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "USB device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement actual USB bulk transfer
                        result.error("NOT_IMPLEMENTED", "USB data reading requires UsbDeviceConnection implementation", null)
                    }
                    "releaseDevice" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val deviceKey = "$vendorId:$productId"
                        
                        claimedUsbDevices.remove(deviceKey)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("USB_ERROR", "USB operation failed: ${e.message}", null)
            }
        }
        
        // HID channel
        // Note: HID devices on Android are accessed via USB Host API
        // HID devices are USB devices with interface class 3 (HID)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HID_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "listDevices" -> {
                        val hidDevicesList = mutableListOf<Map<String, Any>>()
                        val deviceList = usbManager.deviceList
                        
                        // Filter for HID devices (USB interface class 3)
                        for (device in deviceList.values) {
                            for (i in 0 until device.interfaceCount) {
                                val usbInterface = device.getInterface(i)
                                if (usbInterface.interfaceClass == 3) { // HID class
                                    hidDevicesList.add(mapOf(
                                        "vendorId" to device.vendorId,
                                        "productId" to device.productId,
                                        "manufacturer" to (device.manufacturerName ?: ""),
                                        "product" to (device.productName ?: ""),
                                        "serialNumber" to (device.serialNumber ?: ""),
                                        "interfaceId" to usbInterface.id
                                    ))
                                    break // Only add device once
                                }
                            }
                        }
                        
                        result.success(hidDevicesList)
                    }
                    "startListening" -> {
                        // TODO: Implement HID event listening via UsbDeviceConnection
                        // This would require setting up a broadcast receiver for USB device events
                        result.error("NOT_IMPLEMENTED", "HID event listening requires broadcast receiver setup", null)
                    }
                    "stopListening" -> {
                        // TODO: Unregister broadcast receiver
                        result.success(null)
                    }
                    "claimDevice" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val interfaceId = call.argument<Int>("interfaceId") ?: -1
                        
                        val device = findUsbDevice(vendorId, productId)
                        if (device == null) {
                            result.error("DEVICE_NOT_FOUND", "HID device not found", null)
                            return@setMethodCallHandler
                        }
                        
                        // Validate interface ID
                        if (interfaceId < 0 || interfaceId >= device.interfaceCount) {
                            result.error("INVALID_INTERFACE", "Invalid interface ID: $interfaceId", null)
                            return@setMethodCallHandler
                        }
                        
                        val deviceKey = "$vendorId:$productId"
                        
                        if (claimedHidDevices.containsKey(deviceKey)) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        
                        try {
                            val usbInterface = device.getInterface(interfaceId)
                            if (usbInterface.interfaceClass != 3) {
                                result.error("NOT_HID", "Device interface is not a HID device", null)
                                return@setMethodCallHandler
                            }
                            
                            if (usbManager.hasPermission(device)) {
                                claimedHidDevices[deviceKey] = device
                                result.success(true)
                            } else {
                                result.error("PERMISSION_DENIED", "HID device permission not granted", null)
                            }
                        } catch (e: Exception) {
                            result.error("CLAIM_ERROR", "Failed to claim HID device: ${e.message}", null)
                        }
                    }
                    "isClaimed" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val deviceKey = "$vendorId:$productId"
                        result.success(claimedHidDevices.containsKey(deviceKey))
                    }
                    "sendData" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val dataList = call.argument<List<Int>>("data") ?: emptyList()
                        val data = ByteArray(dataList.size) { i -> (dataList[i] and 0xFF).toByte() }
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedHidDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "HID device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement HID report sending via UsbDeviceConnection.controlTransfer
                        result.error("NOT_IMPLEMENTED", "HID data sending requires UsbDeviceConnection implementation", null)
                    }
                    "readData" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val length = call.argument<Int>("length") ?: 64
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedHidDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "HID device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement HID report reading
                        result.error("NOT_IMPLEMENTED", "HID data reading requires UsbDeviceConnection implementation", null)
                    }
                    "sendFeatureReport" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val reportId = call.argument<Int>("reportId") ?: 0
                        val dataList = call.argument<List<Int>>("data") ?: emptyList()
                        val data = ByteArray(dataList.size) { i -> (dataList[i] and 0xFF).toByte() }
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedHidDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "HID device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement HID feature report sending
                        result.error("NOT_IMPLEMENTED", "HID feature report sending requires UsbDeviceConnection implementation", null)
                    }
                    "getFeatureReport" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val reportId = call.argument<Int>("reportId") ?: 0
                        val length = call.argument<Int>("length") ?: 64
                        
                        val deviceKey = "$vendorId:$productId"
                        if (!claimedHidDevices.containsKey(deviceKey)) {
                            result.error("DEVICE_NOT_CLAIMED", "HID device must be claimed first", null)
                            return@setMethodCallHandler
                        }
                        
                        // TODO: Implement HID feature report reading
                        result.error("NOT_IMPLEMENTED", "HID feature report getting requires UsbDeviceConnection implementation", null)
                    }
                    "releaseDevice" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 0
                        val productId = call.argument<Int>("productId") ?: 0
                        val deviceKey = "$vendorId:$productId"
                        
                        claimedHidDevices.remove(deviceKey)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("HID_ERROR", "HID operation failed: ${e.message}", null)
            }
        }
        
        // Raw print channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RAW_PRINT_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "printRaw" -> {
                    try {
                        val printerName = call.argument<String>("printerName") ?: ""
                        val data = call.argument<ByteArray>("data") ?: byteArrayOf()
                        val jobName = call.argument<String>("jobName") ?: "Xapner QZ Tray Raw Print"
                        
                        // Print raw bytes using Android PrintManager
                        val printManager = getSystemService(Context.PRINT_SERVICE) as PrintManager
                        val printAttributes = PrintAttributes.Builder()
                            .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                            .build()
                        
                        val inputStream = ByteArrayInputStream(data)
                        val documentAdapter = RawPrintDocumentAdapter(inputStream, jobName)
                        
                        val printJob = printManager.print(jobName, documentAdapter, printAttributes)
                        
                        result.success(printJob != null)
                    } catch (e: Exception) {
                        result.error("PRINT_ERROR", "Failed to print raw data: ${e.message}", null)
                    }
                }
                "isSupported" -> {
                    result.success(true) // Raw printing is supported on Android
                }
                else -> result.notImplemented()
            }
        }
    }

    // Helper function to find USB device by vendor and product ID
    private fun findUsbDevice(vendorId: Int, productId: Int): UsbDevice? {
        val deviceList = usbManager.deviceList
        for (device in deviceList.values) {
            if (device.vendorId == vendorId && device.productId == productId) {
                return device
            }
        }
        return null
    }
}

// Simple PrintDocumentAdapter for raw byte printing
class RawPrintDocumentAdapter(
    private val inputStream: ByteArrayInputStream,
    private val jobName: String
) : PrintDocumentAdapter() {
    
    override fun onWrite(
        pages: Array<out PageRange>?,
        destination: android.os.ParcelFileDescriptor?,
        cancellationSignal: android.os.CancellationSignal?,
        callback: WriteResultCallback?
    ) {
        if (destination == null || callback == null) {
            return
        }
        
        try {
            val outputStream = android.os.ParcelFileDescriptor.AutoCloseOutputStream(destination)
            inputStream.copyTo(outputStream)
            outputStream.close()
            inputStream.close()
            
            callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
        } catch (e: IOException) {
            callback?.onWriteFailed(e.message)
        }
    }
    
    override fun onLayout(
        oldAttributes: PrintAttributes?,
        newAttributes: PrintAttributes?,
        cancellationSignal: android.os.CancellationSignal?,
        callback: LayoutResultCallback?,
        extras: android.os.Bundle?
    ) {
        if (cancellationSignal?.isCanceled == true) {
            callback?.onLayoutCancelled()
            return
        }
        
        val info = PrintDocumentInfo.Builder(jobName)
            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
            .setPageCount(PrintDocumentInfo.PAGE_COUNT_UNKNOWN)
            .build()
        
        callback?.onLayoutFinished(info, true)
    }
}

