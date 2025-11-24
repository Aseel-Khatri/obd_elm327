import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// Installs handlers and exposes a stream of formatted errors.
class ErrorReporter {
  ErrorReporter._();
  static final ErrorReporter I = ErrorReporter._();

  final _controller = StreamController<String>.broadcast();
  Stream<String> get stream => _controller.stream;

  bool _installed = false;

  void install() {
    if (_installed) return;
    _installed = true;

    // Replace the ugly grey box.
    ErrorWidget.builder = (FlutterErrorDetails details) {
      final text = _formatFlutterError(details);
      _controller.add(text);
      return _InlineErrorBox(message: text);
    };

    // Framework errors.
    FlutterError.onError = (FlutterErrorDetails details) {
      final text = _formatFlutterError(details);
      _controller.add(text);
      FlutterError.dumpErrorToConsole(details);
    };

    // Uncaught async errors from engine/platform.
    PlatformDispatcher.instance.onError = (error, stack) {
      final text = _formatError(error, stack);
      _controller.add(text);
      return true; // handled
    };
  }

  void dispose() => _controller.close();
}

String _formatFlutterError(FlutterErrorDetails d) {
  final exception = d.exceptionAsString();
  final stack = d.stack?.toString() ?? '(no stack trace)';
  return '[FlutterError]\n$exception\n\nStack:\n$stack';
}

String _formatError(Object error, StackTrace stack) {
  return '[Error]\n$error\n\nStack:\n$stack';
}

/// Full-screen overlay that shows the latest error with copy button.
class ErrorOverlay extends StatefulWidget {
  const ErrorOverlay({super.key});

  @override
  State<ErrorOverlay> createState() => _ErrorOverlayState();
}

class _ErrorOverlayState extends State<ErrorOverlay> {
  String? latest;
  late final StreamSubscription<String> _sub;

  @override
  void initState() {
    super.initState();
    // Make sure handlers are installed.
    ErrorReporter.I.install();
    _sub = ErrorReporter.I.stream.listen((e) {
      if (!mounted) return;
      setState(() => latest = e);
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (latest == null) return const SizedBox.shrink();

    return Material(
      color: Colors.black.withOpacity(0.85),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.error, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Unhandled Error',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => setState(() => latest = null),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111315),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Scrollbar(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        latest!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  FilledButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: latest!));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                      }
                    },
                    child: const Text('Copy error'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => latest = null),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline box that replaces broken widgets during build.
class _InlineErrorBox extends StatelessWidget {
  final String message;
  const _InlineErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF2A1B1B),
      padding: const EdgeInsets.all(8),
      child: SelectableText(
        message,
        style: const TextStyle(
          color: Color(0xFFFFCACA),
          fontFamily: 'monospace',
          fontSize: 11.5,
          height: 1.3,
        ),
      ),
    );
  }
}
