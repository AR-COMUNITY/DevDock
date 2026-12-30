/// Prepares untrusted log text for display and copying.
///
/// Removes terminal controls and characters that reorder text, and hides
/// values that look like a secret.
String cleanLogText(String text) {
  var clean = text
      .replaceAll(_escapes, '')
      .replaceAll('\t', '  ')
      .replaceAll(_controls, '');
  if (clean.length > _maxLength) clean = '${clean.substring(0, _maxLength)}…';
  return clean
      .replaceAllMapped(_assigned, (m) => '${m[1]}$_hidden')
      .replaceAllMapped(_userInfo, (m) => '${m[1]}$_hidden@')
      .replaceAll(_tokens, _hidden);
}

/// The variable a build needs but does not have, such as `API_URL`.
String? missingVariable(Iterable<String> lines) {
  for (final line in lines) {
    final match = _missing.firstMatch(line);
    if (match != null) return match[1];
  }
  return null;
}

bool isLogError(String text) => _error.hasMatch(text);

const _hidden = '••••••';
const _maxLength = 4000;

/// CSI, OSC and single character sequences.
final _escapes = RegExp(
  '\u001b(?:\\[[0-?]*[ -/]*[@-~]|\\][^\u0007\u001b]*(?:\u0007|\u001b\\\\)?|[@-Z\\\\-_])',
);
final _controls = RegExp(
  '[\u0000-\u001f\u007f-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]',
);
final _assigned = RegExp(
  r'((?:token|secret|passw(?:or)?d|pwd|api[-_]?key|private[-_]?key|'
  r'authorization|cookie|credential)[\w-]*["'
  "'"
  r']?\s*[=:]\s*)(?:(?:bearer|basic)\s+)?[^\s,;]+',
  caseSensitive: false,
);
final _userInfo = RegExp(r'(\w+://)[^\s/@]+@');
final _tokens = RegExp(
  r'\b(?:gh[pousr]_\w{16,}|github_pat_\w{16,}|sbp_\w{16,}|sk[-_][\w-]{16,}|'
  r'eyJ[\w-]{8,}\.[\w-]+\.[\w-]+)|\b(?<=bearer\s)[\w.~+/-]{8,}=*',
  caseSensitive: false,
);
final _missing = RegExp(
  r'\b([A-Z][A-Z0-9_]{2,})\b (?:is required|is missing|is not (?:set|defined))',
);
final _error = RegExp(
  r'^(?:error\b|fatal\b|failed\b)|exited with code [1-9]|\berr!',
  caseSensitive: false,
);
