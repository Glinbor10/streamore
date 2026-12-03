/// Message shown when the cause of a playback error is unknown.
const genericPlaybackError = 'No se pudo reproducir esta emisión.';

final _denied = RegExp(
  r'forbidden|unauthorized|access denied|(?:error|returned) (?:401|403)\b',
  caseSensitive: false,
);
final _missing = RegExp(
  r'not found|(?:error|returned) 404\b',
  caseSensitive: false,
);
final _connection = RegExp(
  '^tcp:|timed out|timeout|connection|network',
  caseSensitive: false,
);
final _format = RegExp(
  'recognize file format|codec|unsupported',
  caseSensitive: false,
);

/// Plain-language cause for the text the player reports on an error.
///
/// The raw text is never returned: failures often quote the stream URL, and
/// Xtream URLs carry the account's username and password.
String describePlaybackError(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return genericPlaybackError;
  if (_denied.hasMatch(text)) return 'El proveedor rechazó la conexión.';
  if (_missing.hasMatch(text)) return 'El proveedor no tiene este contenido.';
  if (_connection.hasMatch(text)) {
    return 'Se perdió la conexión con el proveedor.';
  }
  if (_format.hasMatch(text)) {
    return 'El formato de este vídeo no es compatible.';
  }
  return genericPlaybackError;
}
