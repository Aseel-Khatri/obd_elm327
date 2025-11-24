import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../models/dtc_model.dart';
import '../transport/obd_transport.dart';
import '../elm327/elm327_driver.dart';

part 'obd_state.dart';

class ObdCubit extends Cubit<ObdState> {
  final ObdTransport transport;
  late final Elm327Driver _elm;

  StreamSubscription<ObdScanResult>? _scanSub;
  Timer? _scanTimer;
  StreamSubscription<String>? _lineSub;

  ObdCubit({required this.transport}) : super(const ObdState()) {
    _elm = Elm327Driver(transport);
    // Don't auto-attach - will attach on connection for proper cleanup
  }

  // Getter to check connection status
  bool get isConnected => state.connected;

  // Getter to check if currently scanning
  bool get isScanning => state.scanning;

  // Getter to check if connecting
  bool get isConnecting => state.connecting;

  // Getter to check if loading (fetching DTCs, etc)
  bool get isLoading => state.loading;

  // Getter for connected device ID
  String? get connectedDeviceId => state.connectedDeviceId;

  // Getter for discovered devices
  List<ObdScanResult> get devices => state.devices;

  // Getter for DTCs
  List<DtcCode> get dtcs => state.dtcs;

  // Getter for error message
  String? get error => state.error;

  Future<void> ensureBtPerms() async {
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    // For older Android, discovery needs location:
    await Permission.locationWhenInUse.request();
  }

  Future<void> startScan({String? filter}) async {
    if (state.scanning) return;

    await _scanSub?.cancel();
    _scanTimer?.cancel(); // Clear old timer

    print('[ObdCubit] startScan LIVE MODE');
    emit(state.copyWith(scanning: true, devices: [], error: null));

    _scanSub = transport.scanResults.listen(
          (d) {
        print('[ObdCubit] 🔵 ${d.name} (${d.id})');
        final map = {for (final x in state.devices) x.id: x};
        map[d.id] = d;
        emit(state.copyWith(devices: map.values.toList()));
      },
    );

    await transport.startScan(nameFilter: filter);

    // NO timeout timer! Manual stop only
  }

  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    await _scanSub?.cancel();
    _scanSub = null;

    try {
      await transport.stopScan();
    } catch (e) {
      print('[ObdCubit] stopScan error: $e');
    }

    if (state.scanning) {
      emit(state.copyWith(scanning: false));
    }
  }

  // In obd_cubit.dart, update connect method:
  Future<void> connect(String id) async {
    await stopScan();
    if (state.connecting) return;

    // If already connected, disconnect first
    if (state.connected) {
      print('[ObdCubit] Already connected, disconnecting first...');
      await disconnect();
      // Wait a bit for cleanup to complete
      await Future.delayed(const Duration(milliseconds: 300));
    }

    emit(state.copyWith(connecting: true, error: null));
    print('[ObdCubit] connecting to $id ...');

    try {
      // Detach old driver state before reconnecting
      await _elm.detach();

      await transport.connect(id);
      print('[ObdCubit] transport.connect OK');

      // Re-attach driver to new connection
      await _elm.attach();

      emit(state.copyWith(connected: true, connectedDeviceId: id));

      print('[ObdCubit] initAdapter ...');
      await _elm.initAdapter();
      print('[ObdCubit] initAdapter OK');

      emit(state.copyWith(connecting: false));
    } catch (e, st) {
      print('[ObdCubit] connect failed: $e\n$st');
      emit(state.copyWith(
        connecting: false,
        connected: false,
        error: 'Connection failed: ${e.toString()}',
      ));
      try { await transport.disconnect(); } catch (_) {}
    }
  }

  @override
  Future<void> close() {
    _scanTimer?.cancel();
    _scanSub?.cancel();
    _lineSub?.cancel();
    return super.close();
  }

  Future<void> disconnect() async {
    print('[ObdCubit] disconnect called');

    // Cancel subscriptions
    _scanTimer?.cancel();
    _scanTimer = null;
    await _scanSub?.cancel();
    _scanSub = null;
    await _lineSub?.cancel();
    _lineSub = null;

    // Detach ELM driver (clears queue and listeners)
    await _elm.detach();

    // Disconnect transport
    try {
      await transport.disconnect();
    } catch (e) {
      print('[ObdCubit] Transport disconnect error: $e');
    }

    emit(state.copyWith(
      connected: false,
      connectedDeviceId: null,
      scanning: false,
      devices: [],
      dtcs: <DtcCode>[], // Clear DTCs on disconnect
      loading: false,
      error: null,
    ));

    print('[ObdCubit] disconnect complete');
  }
  Future<void> fetchDTCs() async {
    if (!state.connected) return;
    emit(state.copyWith(loading: true, error: null));
    try {
      final codes = await _elm.readDTCs();
      final dtcObjects = codes.map((code) => DtcCode.fromCode(code)).toList();
      emit(state.copyWith(loading: false, dtcs: dtcObjects));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> clearDTCs() async {
    if (!state.connected) return;
    emit(state.copyWith(loading: true, error: null));
    try {
      await _elm.send('04'); // Mode 04 = clear
      emit(state.copyWith(loading: false, dtcs: const <DtcCode>[]));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  // Send raw OBD command and get response
  Future<String> sendCommand(String cmd) async {
    if (!state.connected) throw Exception('Not connected');
    return await _elm.send(cmd);
  }
}