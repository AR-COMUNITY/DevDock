import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';

/// Turns the log file of a job into lines. Each line starts with its time, and
/// some with a command for the log view of GitHub.
Iterable<LogChunk> parseJobLog(String text, {bool isTruncated = false}) sync* {
  var lines = text.replaceFirst('\u{FEFF}', '').split('\n');
  if (lines.last.isEmpty) lines = lines.sublist(0, lines.length - 1);
  if (isTruncated) {
    yield const LogChunk('Only the end of this log is shown.');
    // The first line is most likely cut in half.
    lines = lines.skip(1).toList();
  }
  for (final line in lines) {
    final match = _line.firstMatch(line.trimRight());
    if (match == null) continue;
    final command = match[2];
    final content = match[3]!;
    if (command == 'endgroup') continue;
    yield LogChunk(switch (command) {
      'error' => 'Error: $content',
      'warning' => 'Warning: $content',
      _ => content,
    }, time: DateTime.tryParse(match[1] ?? '')?.toUtc());
  }
}

final _line = RegExp(
  r'^(?:(\d{4}-\d\d-\d\dT[\d:]+(?:\.\d+)?Z) ?)?(?:##\[([a-z]+)\])?(.*)$',
);
