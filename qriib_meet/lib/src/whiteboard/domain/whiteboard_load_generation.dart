class WhiteboardLoadGeneration {
  int _current = 0;
  bool _closed = false;

  int get current => _current;
  bool get isClosed => _closed;

  int begin() =>
      tryBegin() ??
      (throw StateError('Cannot begin a closed whiteboard load lifetime'));

  int? tryBegin() {
    if (_closed) return null;
    return ++_current;
  }

  bool isCurrent(int generation) => !_closed && generation == _current;

  void invalidate() {
    _current += 1;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _current += 1;
  }
}

class WhiteboardHostReadyHandshake {
  int? _inFlightGeneration;
  int? _sentGeneration;

  bool begin(int generation) {
    if (_inFlightGeneration == generation || _sentGeneration == generation) {
      return false;
    }
    _inFlightGeneration = generation;
    return true;
  }

  void finish(int generation, {required bool sent}) {
    if (_inFlightGeneration != generation) return;
    _inFlightGeneration = null;
    if (sent) _sentGeneration = generation;
  }
}
