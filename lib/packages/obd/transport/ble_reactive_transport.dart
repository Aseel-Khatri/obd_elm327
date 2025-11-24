import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'obd_transport.dart';

class BleReactiveTransport implements ObdTransport {
  final FlutterReactiveBle _ble = FlutterReactiveBle();
  final Uuid serviceUuid;          // TODO: your serial/UART-like service
  final Uuid txCharacteristic;     // write
  final Uuid rxCharacteristic;     // notify
  StreamSubscription<DiscoveredDevice>? _scanSub;
  final _scanCtrl = StreamController<ObdScanResult>.broadcast();
  final _lineCtrl = StreamController<String>.broadcast();
  StreamSubscription<ConnectionStateUpdate>? _connSub;
  StreamSubscription<List<int>>? _notifySub;
  String? _deviceId;

  // Line buffer
  final _buffer = StringBuffer();

  BleReactiveTransport({
    required this.serviceUuid,
    required this.txCharacteristic,
    required this.rxCharacteristic,
  });

  @override
  Stream<String> get lines => _lineCtrl.stream;
  @override
  Stream<ObdScanResult> get scanResults => _scanCtrl.stream;

  @override
  Future<void> startScan({String? nameFilter}) async {
    await _scanSub?.cancel();
    _scanSub = _ble.scanForDevices(withServices: []).listen((d) {
      if (nameFilter == null || d.name.toLowerCase().contains(nameFilter.toLowerCase())) {
        _scanCtrl.add(ObdScanResult(id: d.id, name: d.name));
      }
    });
  }

  @override
  Future<void> stopScan() async {
    await _scanSub?.cancel();
  }

  @override
  Future<void> connect(String deviceId) async {
    _deviceId = deviceId;
    _connSub?.cancel();
    _connSub = _ble.connectToDevice(id: deviceId, connectionTimeout: const Duration(seconds: 10)).listen((u) async {
      if (u.connectionState == DeviceConnectionState.connected) {
        final rx = QualifiedCharacteristic(serviceId: serviceUuid, characteristicId: rxCharacteristic, deviceId: deviceId);
        final tx = QualifiedCharacteristic(serviceId: serviceUuid, characteristicId: txCharacteristic, deviceId: deviceId);

        _notifySub?.cancel();
        _notifySub = _ble.subscribeToCharacteristic(rx).listen((data) {
          final str = ascii.decode(data, allowInvalid: true);
          _pushIntoLineBuffer(str);
        }, onError: (e) { if (kDebugMode) print('notify error: $e'); });

        // quick test write to ensure it works
        await _ble.writeCharacteristicWithoutResponse(tx, value: ascii.encode('AT\r'));
      }
    });
  }

  @override
  Future<void> disconnect() async {
    await _notifySub?.cancel();
    await _connSub?.cancel();
    _deviceId = null;
  }

  @override
  Future<void> write(String asciiCmd) async {
    if (_deviceId == null) return;
    final tx = QualifiedCharacteristic(serviceId: serviceUuid, characteristicId: txCharacteristic, deviceId: _deviceId!);
    await _ble.writeCharacteristicWithoutResponse(tx, value: ascii.encode(asciiCmd));
  }

  @override
  bool get isConnected => _deviceId != null;

  void _pushIntoLineBuffer(String chunk) {
    _buffer.write(chunk);
    // ELM lines end with \r, prompt is ">"
    String s = _buffer.toString();
    int idx;
    while ((idx = s.indexOf('\r')) >= 0) {
      final line = s.substring(0, idx).trim();
      if (line.isNotEmpty) _lineCtrl.add(line);
      s = s.substring(idx + 1);
    }
    _buffer.clear();
    _buffer.write(s);
    if (s.contains('>')) {
      _lineCtrl.add('>');              // mark prompt
      _buffer.clear();
    }
  }
}
