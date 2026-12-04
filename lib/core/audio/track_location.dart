/// Whether [location] (a `Track.filePath`) is an http(s) URL to stream,
/// rather than a file on this device. The one place that decides it.
bool isRemoteAudio(String location) {
  final l = location.trimLeft().toLowerCase();
  return l.startsWith('https://') || l.startsWith('http://');
}
