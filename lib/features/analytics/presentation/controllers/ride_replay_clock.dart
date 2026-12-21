import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../enums/ride_replay_speed.dart';

class RideReplayClock extends ChangeNotifier {
  RideReplayClock({
    required int durationMs,
    RideReplaySpeed speed = RideReplaySpeed.initial,
  }) : _durationMs = math.max(0, durationMs),
       _speed = speed;

  static const int reducedStepMs = 1000;
  static const int maxFrameMs = 1000;

  int _durationMs;
  int _elapsedMs = 0;
  int _pendingMs = 0;
  bool _playing = false;
  bool _started = false;
  RideReplaySpeed _speed;

  int get durationMs => _durationMs;
  int get elapsedMs => _elapsedMs;
  bool get playing => _playing;
  RideReplaySpeed get speed => _speed;
  bool get finished => _durationMs > 0 && _elapsedMs >= _durationMs;
  bool get started => _started;

  void play() {
    if (_durationMs <= 0 || _playing) {
      return;
    }
    if (finished) {
      _elapsedMs = 0;
    }
    _playing = true;
    _started = true;
    _pendingMs = 0;
    notifyListeners();
  }

  void pause() {
    if (!_playing) {
      return;
    }
    _playing = false;
    _pendingMs = 0;
    notifyListeners();
  }

  void toggle() => _playing ? pause() : play();

  void seek({required int elapsedMs}) {
    final next = elapsedMs.clamp(0, _durationMs);
    if (next == _elapsedMs) {
      return;
    }
    _elapsedMs = next;
    _started = true;
    _pendingMs = 0;
    notifyListeners();
  }

  void changeSpeed({required RideReplaySpeed speed}) {
    if (speed == _speed) {
      return;
    }
    _speed = speed;
    notifyListeners();
  }

  void reset({required int durationMs}) {
    _durationMs = math.max(0, durationMs);
    _elapsedMs = 0;
    _pendingMs = 0;
    _playing = false;
    _started = false;
    notifyListeners();
  }

  void advance({required int realMs, bool stepped = false}) {
    if (!_playing || realMs <= 0) {
      return;
    }
    _pendingMs += math.min(realMs, maxFrameMs);
    if (stepped && _pendingMs < reducedStepMs) {
      return;
    }
    final next = _elapsedMs + _pendingMs * _speed.factor;
    _pendingMs = 0;
    _elapsedMs = math.min(next, _durationMs);
    if (_elapsedMs >= _durationMs) {
      _playing = false;
    }
    notifyListeners();
  }
}
