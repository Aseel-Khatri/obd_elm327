class DebugLogger {
  static final List<String> logs = [];
  static Function(String)? onLog;

  static void log(String message) {
    final timestamp = DateTime.now().toString().substring(11, 19);
    final logMessage = '[$timestamp] $message';
    logs.insert(0, logMessage);
    if (logs.length > 100) logs.removeLast();
    print(logMessage); // Console
    onLog?.call(logMessage); // UI callback
  }
}