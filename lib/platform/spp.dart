import 'dart:async';
import 'package:flutter/services.dart';

class Spp {
  static const _m = MethodChannel('spp/methods');
  static const _e = EventChannel('spp/events');
  static const _scanE = EventChannel('spp/scan');
  static const _scanM = MethodChannel('spp/scan_methods');
  static const _debugChannel = MethodChannel('spp/debug');


  static Future<String> getDebugLogs() async {
    return await _debugChannel.invokeMethod('getLogs') ?? '';
  }

  static Stream<Map<String, String>> discoveryStream() =>
      _scanE.receiveBroadcastStream().map((e) => (e as Map).cast<String, String>());

  static Future<bool> startDiscovery() async {
    final result = await _scanM.invokeMethod('startDiscovery');
    return result == true;
  }
  static Future<void> cancelDiscovery() => _scanM.invokeMethod('cancelDiscovery');
  static Future<bool> createBond(String id) async =>
      (await _scanM.invokeMethod('createBond', {'id': id})) == true;

  static Stream<String> lines({bool splitOnCR = true}) =>
      _e.receiveBroadcastStream().map((e) => e as String).transform(
        splitOnCR ? const _CrlfSplitter() : StreamTransformer.fromHandlers(),
      );

  static Future<List<Map<String, String>>> bondedDevices() async {
    final list = await _m.invokeMethod<List<dynamic>>('bondedDevices');
    return (list ?? []).cast<Map>().map((m) => {'id': m['id'] as String, 'name': m['name'] as String}).toList();
  }

  static Future<void> connect(String id) => _m.invokeMethod('connect', {'id': id});
  static Future<void> disconnect() => _m.invokeMethod('disconnect');
  static Future<void> write(String ascii) => _m.invokeMethod('write', {'data': ascii});
}

// splits incoming chunks into \r-terminated lines and emits '>' as its own line
class _CrlfSplitter extends StreamTransformerBase<String, String> {
  const _CrlfSplitter();
  @override
  Stream<String> bind(Stream<String> stream) async* {
    final buf = StringBuffer();
    await for (final chunk in stream) {
      var s = chunk;
      // emit prompt markers if present
      if (s.contains('>')) {
        final parts = s.split('>');
        for (var i = 0; i < parts.length; i++) {
          s = parts[i];
          if (s.isNotEmpty) {
            buf.write(s);
          }
          if (i < parts.length - 1) {
            if (buf.isNotEmpty) { yield buf.toString().trim(); buf.clear(); }
            yield '>';
          }
        }
        continue;
      }
      buf.write(s);
      var str = buf.toString();
      int idx;
      while ((idx = str.indexOf('\r')) >= 0) {
        final line = str.substring(0, idx).trim();
        if (line.isNotEmpty) yield line;
        str = str.substring(idx + 1);
      }
      buf.clear();
      buf.write(str);
    }
    if (buf.isNotEmpty) yield buf.toString().trim();
  }
}
