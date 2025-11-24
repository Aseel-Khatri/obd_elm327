import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../platform/spp.dart';
import 'obd_transport.dart';

// ============================================================================
// ANDROID-SPECIFIC TRANSPORT FOR OBD-II via SPP
// ============================================================================
// This implementation is specifically for ANDROID devices only.
// It uses SPP (Serial Port Profile) for Bluetooth Classic communication.
//
// iOS would require a completely different implementation using the
// External Accessory Framework (not included here).
// ============================================================================

/// Android-specific implementation using SPP (Serial Port Profile)
/// For Bluetooth Classic communication with OBD-II devices
class AndroidSppTransport implements ObdTransport {
  final _scanCtrl = StreamController<ObdScanResult>.broadcast();
  StreamSubscription? _discoverySub;
  bool _isScanning = false;
  bool _isConnected = false; // Track connection state
  final Set<String> _discoveredIds = {}; // Track unique devices

  @override
  Stream<ObdScanResult> get scanResults => _scanCtrl.stream;

  @override
  Stream<String> get lines => Spp.lines();

  @override
  bool get isConnected => _isConnected;

  @override
  Future<void> startScan({String? nameFilter}) async {
    if (_isScanning) return;

    debugPrint('[AndroidSPP] startScan - LIVE MODE');
    _isScanning = true;
    // DON'T clear - _discoveredIds.clear();

    try {
      _discoverySub = Spp.discoveryStream().listen(
            (d) {
          final deviceId = d['id'];
          final deviceName = d['name'] ?? deviceId;

          if (deviceId == null || deviceId.isEmpty) return;
          if (_discoveredIds.contains(deviceId)) return;

          _discoveredIds.add(deviceId);
          debugPrint('[AndroidSPP] ✅ NEW DEVICE => $deviceName ($deviceId)');

          if (nameFilter == null || deviceName!.toLowerCase().contains(nameFilter.toLowerCase())) {
            _scanCtrl.add(ObdScanResult(id: deviceId, name: deviceName ?? 'Unknown'));
          }
        },
        cancelOnError: false,
      );

      await Spp.startDiscovery();

      // Bonded devices pehle add karo
      Future.microtask(() => _addBondedDevices(nameFilter));

      // NO auto-stop timer! User khud stop karega ya connect karega

    } catch (e, st) {
      debugPrint('[AndroidSPP] Error: $e');
      _isScanning = false;
      await _discoverySub?.cancel();
    }
  }

  Future<void> _addBondedDevices(String? nameFilter) async {
    try {
      final bonded = await Spp.bondedDevices();
      debugPrint('[SPP] Found ${bonded.length} bonded devices');

      for (final d in bonded) {
        final id = d['id'];
        final name = d['name'] ?? id;

        if (id == null || id.isEmpty) continue;

        // Skip if already discovered
        if (_discoveredIds.contains(id)) continue;
        _discoveredIds.add(id);

        if (nameFilter == null ||
            name!.toLowerCase().contains(nameFilter.toLowerCase())) {
          _scanCtrl.add(ObdScanResult(id: id, name: name ?? 'Unknown'));
        }
      }
    } catch (e) {
      debugPrint('[SPP] Error getting bonded devices: $e');
    }
  }

  @override
  Future<void> stopScan() async {
    if (!_isScanning) return;

    debugPrint('[SPP] stopScan called');
    _isScanning = false;

    try {
      await Spp.cancelDiscovery();
    } catch (e) {
      debugPrint('[SPP] Error cancelling discovery: $e');
    }

    await _discoverySub?.cancel();
    _discoverySub = null;
  }

  @override
  Future<void> connect(String id) async {
    debugPrint('[AndroidSPP] Connecting to $id');

    // CRITICAL: Stop scan before connecting
    // Bluetooth discovery interferes with connection attempts
    await stopScan();

    await Spp.connect(id);
    _isConnected = true; // Update connection sn      bbnbnnbbnbnnbbn
  }

  @override
  Future<void> disconnect() async {
    debugPrint('[AndroidSPP] Disconnecting');
    await stopScan();
    await Spp.disconnect();
    _isConnected = false;
    _discoveredIds.clear();
  }

  @override
  Future<void> write(String data) async {
    await Spp.write(data);
  }

  void dispose() {
    stopScan();
    _isConnected = false;
    _scanCtrl.close();
  }
}