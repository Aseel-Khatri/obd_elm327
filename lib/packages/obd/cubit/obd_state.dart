part of 'obd_cubit.dart';

class ObdState extends Equatable {
  final bool scanning;
  final bool connecting;
  final bool connected;
  final String? connectedDeviceId;
  final List<ObdScanResult> devices;
  final bool loading;
  final String? error;
  final List<DtcCode> dtcs;

  const ObdState({
    this.scanning = false,
    this.connecting = false,
    this.connected = false,
    this.connectedDeviceId,
    this.devices = const [],
    this.loading = false,
    this.error,
    this.dtcs = const [],
  });

  ObdState copyWith({
    bool? scanning,
    bool? connecting,
    bool? connected,
    String? connectedDeviceId,
    List<ObdScanResult>? devices,
    bool? loading,
    String? error,
    List<DtcCode>? dtcs,
  }) => ObdState(
    scanning: scanning ?? this.scanning,
    connecting: connecting ?? this.connecting,
    connected: connected ?? this.connected,
    connectedDeviceId: connectedDeviceId ?? this.connectedDeviceId,
    devices: devices ?? this.devices,
    loading: loading ?? this.loading,
    error: error,
    dtcs: dtcs ?? this.dtcs,
  );

  @override
  List<Object?> get props => [scanning, connecting, connected, connectedDeviceId, devices, loading, error, dtcs];
}