import 'dart:async';

abstract class ObdTransport {
  Stream<String> get lines; // ASCII lines terminated by \r or \r\n from adapter
  Future<void> startScan({String? nameFilter});
  Stream<ObdScanResult> get scanResults; // emits devices found
  Future<void> stopScan();
  Future<void> connect(String deviceId);
  Future<void> disconnect();
  Future<void> write(String ascii); // e.g. "ATZ\r" or "03\r"
  bool get isConnected;
}
class ObdScanResult {
  final String id;
  final String name;

  ObdScanResult({required this.id, required this.name});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is ObdScanResult && runtimeType == other.runtimeType && id == other.id;
  @override
  int get hashCode => id.hashCode;
  }
