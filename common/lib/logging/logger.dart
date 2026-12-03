import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;

/// Debug-only console logging, chunked so long payloads aren't truncated.
/// Silent in release.
void consoleLog(dynamic data) {
  if (!kDebugMode) return;
  for (final match in RegExp('.{1,800}').allMatches(data.toString())) {
    debugPrint(match.group(0));
  }
}
