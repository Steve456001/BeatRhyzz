import 'package:flutter/foundation.dart';

class GlobalErrorHandler {
  static void handleFlutterError(FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.dumpErrorToConsole(details);
    } else {
      debugPrint('Flutter Error: ${details.exceptionAsString()}');
    }
  }

  static void handleZoneError(Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('═══════════════════════════════');
      debugPrint('UNHANDLED ERROR: $error');
      debugPrint('STACK: $stack');
      debugPrint('═══════════════════════════════');
    } else {
      debugPrint('Unhandled error: $error');
    }
  }
}