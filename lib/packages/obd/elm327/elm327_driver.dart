import 'dart:async';
import '../transport/obd_transport.dart';
import 'debug_logger.dart';

class Elm327Driver {
  final ObdTransport transport;
  final _respCtrl = StreamController<String>.broadcast();
  StreamSubscription<String>? _lineSub;

  final _accum = StringBuffer();
  bool _isAttached = false;

  // Command queue to prevent conflicts
  final List<_QueuedCommand> _commandQueue = [];
  bool _isProcessingQueue = false;

  Elm327Driver(this.transport);

  Stream<String> get rawLines => _respCtrl.stream;

  Future<void> attach() async {
    if (_isAttached) {
      DebugLogger.log('[ELM] Already attached');
      return;
    }

    DebugLogger.log('[ELM] Attaching to transport.lines...');

    // Clean up any previous state
    await _lineSub?.cancel();
    _accum.clear();

    _lineSub = transport.lines.listen(
          (line) {
        DebugLogger.log('[ELM] Raw line: "$line"'); // ⭐ KEY DEBUG

        if (line == '>') {
          final response = _accum.toString().trim();
          DebugLogger.log('[ELM] Got prompt, accumulated: "$response"');

          if (response.isNotEmpty) {
            _respCtrl.add(response);
          }
          _accum.clear();
          return;
        }

        // Skip echo (if present)
        if (line.trim().isEmpty || line.contains('OBDII')) {
          DebugLogger.log('[ELM] Skipping line: "$line"');
          return;
        }

        _accum.writeln(line);
      },
      onError: (e) {
        DebugLogger.log('[ELM] Line stream error: $e');
      },
      onDone: () {
        DebugLogger.log('[ELM] Line stream closed');
        _isAttached = false;
      },
    );

    _isAttached = true;
    DebugLogger.log('[ELM] Attached successfully');
  }

  Future<void> detach() async {
    DebugLogger.log('[ELM] Detaching...');

    await _lineSub?.cancel();
    _lineSub = null;

    _accum.clear();
    _commandQueue.clear();
    _isProcessingQueue = false;
    _isAttached = false;

    DebugLogger.log('[ELM] Detached successfully');
  }

  Future<void> initAdapter() async {
    DebugLogger.log('[ELM] Init started');

    try {
      await send('ATZ');    // reset
      await Future.delayed(Duration(milliseconds: 500));
      await send('ATE0');   // echo off
      await send('ATL0');   // linefeeds off
      await send('ATS0');   // spaces off
      await send('ATSP0');  // auto protocol

      DebugLogger.log('[ELM] Init complete');
    } catch (e) {
      DebugLogger.log('[ELM] Init failed: $e');
      rethrow;
    }
  }

  Future<String> send(String cmdNoCR, {Duration timeout = const Duration(seconds: 10)}) async {
    final completer = Completer<String>();

    // Add to queue
    _commandQueue.add(_QueuedCommand(cmdNoCR, timeout, completer));

    // Start processing queue if not already processing
    if (!_isProcessingQueue) {
      _processQueue();
    }

    return completer.future;
  }

  Future<void> _processQueue() async {
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    while (_commandQueue.isNotEmpty) {
      final cmd = _commandQueue.removeAt(0);

      try {
        final result = await _sendImmediate(cmd.command, timeout: cmd.timeout);
        if (!cmd.completer.isCompleted) {
          cmd.completer.complete(result);
        }
      } catch (e) {
        if (!cmd.completer.isCompleted) {
          cmd.completer.completeError(e);
        }
      }

      // Small delay between commands for stability
      await Future.delayed(const Duration(milliseconds: 50));
    }

    _isProcessingQueue = false;
  }

  Future<String> _sendImmediate(String cmdNoCR, {Duration timeout = const Duration(seconds: 10)}) async {
    DebugLogger.log('[ELM] >>> Sending: $cmdNoCR');

    final completer = Completer<String>();

    // Subscribe to response stream
    StreamSubscription? sub;
    sub = rawLines.listen((response) {
      DebugLogger.log('[ELM] <<< Received: $response');
      if (!completer.isCompleted) {
        completer.complete(response);
        sub?.cancel();
      }
    }, onError: (e) {
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    });

    // Timeout timer
    final timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        DebugLogger.log('[ELM] ⏰ TIMEOUT for: $cmdNoCR');
        completer.completeError(TimeoutException('ELM timeout for $cmdNoCR'));
        sub?.cancel();
      }
    });

    // Send command
    try {
      await transport.write('$cmdNoCR\r');
      final result = await completer.future;
      return result;
    } finally {
      timer.cancel();
      await sub?.cancel();
    }
  }

  Future<List<String>> readDTCs() async {
    final resp = await send('03');
    return parseDtcResponse(resp);
  }

  static List<String> parseDtcResponse(String resp) {
    final hex = resp
        .split(RegExp(r'[\r\n]'))
        .where((l) => l.isNotEmpty && !l.contains('SEARCHING'))
        .map((l) => l.replaceAll(' ', ''))
        .join();
    final start = hex.indexOf('43');
    if (start < 0 || hex.length < start + 4) return [];
    final payload = hex.substring(start + 2);
    final List<String> dtcs = [];
    for (int i = 0; i + 4 <= payload.length; i += 4) {
      final code = payload.substring(i, i + 4);
      if (code == '0000') continue;
      dtcs.add(_decodeDtc(code));
    }
    return dtcs;
  }

  static String _decodeDtc(String fourHex) {
    final n = int.tryParse(fourHex, radix: 16) ?? 0;
    final sysIdx = (n >> 14) & 0x3;
    final system = ['P', 'C', 'B', 'U'][sysIdx];
    final code = n & 0x3FFF;
    final a = ((code >> 12) & 0xF);
    final b = ((code >> 8) & 0xF);
    final c = ((code >> 4) & 0xF);
    final d = (code & 0xF);
    return '$system$a$b$c$d';
  }

  void dispose() {
    detach();
    _respCtrl.close();
  }
}

// Helper class for queued commands
class _QueuedCommand {
  final String command;
  final Duration timeout;
  final Completer<String> completer;

  _QueuedCommand(this.command, this.timeout, this.completer);
}