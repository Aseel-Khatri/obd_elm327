package com.yourapp.obd

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothSocket
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.InputStream
import java.nio.charset.Charset
import java.util.UUID
import kotlin.concurrent.thread
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import io.flutter.embedding.engine.FlutterEngine
import android.util.Log

class SppPlugin: FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private lateinit var appContext: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel

    private val adapter: BluetoothAdapter? = BluetoothAdapter.getDefaultAdapter()
    private var socket: BluetoothSocket? = null
    private var readerThread: Thread? = null
    private var sink: EventChannel.EventSink? = null

    // Standard SPP UUID
    private val sppUuid = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    private val main = Handler(Looper.getMainLooper())
    private val ascii = Charset.forName("US-ASCII")
    private var scanSink: EventChannel.EventSink? = null
    private var scanReceiver: BroadcastReceiver? = null
    private val debugLogs = mutableListOf<String>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext

        methodChannel = MethodChannel(binding.binaryMessenger, "spp/methods")
        methodChannel.setMethodCallHandler(this)
        eventChannel = EventChannel(binding.binaryMessenger, "spp/events")
        eventChannel.setStreamHandler(this)

        MethodChannel(binding.binaryMessenger, "spp/debug")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getLogs" -> {
                        result.success(debugLogs.takeLast(100).joinToString("\n"))
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(binding.binaryMessenger, "spp/scan")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    scanSink = events
                    Log.d("SPP", "SCAN onListen")
                }
                override fun onCancel(arguments: Any?) {
                    Log.d("SPP", "SCAN onCancel")
                    scanSink = null
                }
            })

        // NEW: discovery method channel
        MethodChannel(binding.binaryMessenger, "spp/scan_methods")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startDiscovery" -> { startDiscovery(); result.success(true) }
                    "cancelDiscovery" -> {
                        BluetoothAdapter.getDefaultAdapter()?.cancelDiscovery()
                        result.success(true)
                    }
                    "createBond" -> {
                        val id = call.argument<String>("id")
                        val dev = BluetoothAdapter.getDefaultAdapter()?.getRemoteDevice(id)
                        @Suppress("MissingPermission")
                        val ok = dev?.createBond() ?: false
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }

    }
    private fun debugLog(msg: String) {
        val timestamp = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US)
            .format(java.util.Date())
        val logMsg = "[$timestamp] $msg"

        // Console mein log karo
        android.util.Log.d("SPP", msg)

        // Store int the list (for UI)
        debugLogs.add(logMsg)
        if (debugLogs.size > 200) debugLogs.removeAt(0)
    }
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)

        try {
            BluetoothAdapter.getDefaultAdapter()?.cancelDiscovery()
            scanReceiver?.let { appContext.unregisterReceiver(it) }
        } catch (_: Throwable) {}
        scanReceiver = null
    }
    private fun registerScanChannels(flutterEngine: FlutterEngine) {
        // Event channel for discovery results
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "spp/scan")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    scanSink = events
                }
                override fun onCancel(arguments: Any?) {
                    scanSink = null
                }
            })
    }

    private fun registerScanMethods(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "spp/scan_methods")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startDiscovery" -> {
                        startDiscovery()
                        result.success(true)
                    }
                    "cancelDiscovery" -> {
                        BluetoothAdapter.getDefaultAdapter()?.cancelDiscovery()
                        result.success(true)
                    }
                    "createBond" -> {
                        val id = call.argument<String>("id")
                        val dev = BluetoothAdapter.getDefaultAdapter()?.getRemoteDevice(id)
                        @Suppress("MissingPermission")
                        val ok = dev?.createBond() ?: false
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }
    @Suppress("MissingPermission")
    private fun startDiscovery() {
        val adapter = BluetoothAdapter.getDefaultAdapter() ?: return

        // Unregister any previous receiver
        try { scanReceiver?.let { appContext.unregisterReceiver(it) } } catch (_: Throwable) {}
        scanReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    BluetoothDevice.ACTION_FOUND -> {
                        val dev: BluetoothDevice? =
                            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
                        val addr = dev?.address ?: return
                        val name = dev.name ?: addr
                        debugLog("FOUND: $name ($addr)")
                        main.post { scanSink?.success(mapOf("id" to addr, "name" to name)) }
                    }
                    BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> {
                        debugLog("DISCOVERY_FINISHED")
                        // DO NOT endOfStream() here. Leave stream open.
                        // Optionally unregister now if you want:
//                        try { appContext.unregisterReceiver(this) } catch (_: Throwable) {}
//                        scanReceiver = null
                    }
                }
            }
        }

        val filter = IntentFilter().apply {
            addAction(BluetoothDevice.ACTION_FOUND)
            addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED)
        }

        appContext.registerReceiver(scanReceiver, filter)
        adapter.cancelDiscovery()
        val ok = adapter.startDiscovery()
        debugLog("startDiscovery() called, ok=$ok")
    }
    @Suppress("MissingPermission")
    private fun cancelDiscovery() {
        val adapter = BluetoothAdapter.getDefaultAdapter() ?: return

        debugLog("cancelDiscovery called")

        // Force cancel any ongoing discovery
        if (adapter.isDiscovering) {
            adapter.cancelDiscovery()
            debugLog("Active discovery cancelled")
        }

        // Unregister receiver
        try {
            scanReceiver?.let {
                appContext.unregisterReceiver(it)
                debugLog("Receiver unregistered")
            }
        } catch (_: Throwable) {}

        scanReceiver = null
        debugLog("DISCOVERY_CANCELLED - cleanup done")
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "bondedDevices" -> {
                val list = adapter?.bondedDevices?.map { mapOf("id" to it.address, "name" to (it.name ?: it.address)) } ?: emptyList()
                result.success(list)
            }
            "connect" -> {
                val id = call.argument<String>("id")!!
                thread {
                    try {
                        debugLog("🔵 Connecting to $id...")
                        val dev: BluetoothDevice = adapter!!.getRemoteDevice(id)
                        val sock = dev.createRfcommSocketToServiceRecord(sppUuid)

                        adapter.cancelDiscovery()
                        debugLog("Attempting socket connect...")
                        sock.connect()
                        debugLog("✅ Socket connected!")

                        socket = sock
                        debugLog("Starting reader thread...")
                        startReader(sock.inputStream)

                        main.post { result.success(true) }
                    } catch (t: Throwable) {
                        android.util.Log.e("SPP", "❌ Connect failed: ${t.message}", t)
                        main.post { result.error("CONNECT_FAIL", t.message, null) }
                    }
                }
            }
            "disconnect" -> {
                try { socket?.close() } catch (_: Throwable) {}
                socket = null
                result.success(true)
            }
            "write" -> {
                val data = call.argument<String>("data")!!
                val s = socket
                if (s == null) { result.error("NOT_CONNECTED", "Socket null", null); return }
                thread {
                    try {
                        s.outputStream.write(data.toByteArray(ascii))
                        s.outputStream.flush()
                        main.post { result.success(true) }
                    } catch (t: Throwable) {
                        main.post { result.error("WRITE_FAIL", t.message, null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun startReader(inp: InputStream) {
        readerThread?.interrupt()
        readerThread = thread {
            debugLog("🟢 Reader thread STARTED")
            val buf = ByteArray(1024)
            var bytesRead = 0

            while (!Thread.currentThread().isInterrupted) {
                val n = try {
                    inp.read(buf)
                } catch (e: Throwable) {
                    android.util.Log.e("SPP", "❌ Read error: ${e.message}")
                    -1
                }

                if (n <= 0) {
                    debugLog("🔴 Reader ending, n=$n")
                    break
                }

                bytesRead += n
                val chunk = String(buf, 0, n, ascii)
                debugLog("📥 Read $n bytes: '$chunk'")

                main.post {
                    if (sink == null) {
                        android.util.Log.e("SPP", "❌ sink is NULL!")
                    } else {
                        debugLog("✅ Sending to sink: '$chunk'")
                        sink?.success(chunk)
                    }
                }
            }

            debugLog("Reader stopped, total bytes: $bytesRead")
            main.post { sink?.endOfStream() }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) { sink = events }
    override fun onCancel(arguments: Any?) { sink = null }
}