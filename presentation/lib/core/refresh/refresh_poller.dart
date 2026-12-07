import 'dart:async';
import 'dart:math' as math;

final class RefreshPoller {
  RefreshPoller(this._onRefresh);

  final Future<void> Function() _onRefresh;
  Timer? _timer;
  bool _started = false;
  bool _activeAlerts = false;
  bool _live = false;
  bool _running = false;
  bool _disposed = false;
  int _failures = 0;

  static const liveInterval = Duration(seconds: 30);
  static const activeInterval = Duration(seconds: 60);
  static const idleInterval = Duration(minutes: 5);
  static const maximumBackoff = Duration(minutes: 15);

  /// [live]: the open event is live; with active alerts that polls at [liveInterval], matching the backend sync.
  void start({required bool hasActiveAlerts, bool live = false}) {
    if (_disposed) return;
    if (_started && _activeAlerts == hasActiveAlerts && _live == live) return;
    _activeAlerts = hasActiveAlerts;
    _live = live;
    _started = true;
    _failures = 0;
    _schedule(_baseInterval);
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    _started = false;
  }

  void resume() {
    if (_disposed) return;
    if (!_started) {
      _started = true;
      _schedule(_baseInterval);
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _started = false;
    _activeAlerts = false;
    _live = false;
    _failures = 0;
  }

  Future<void> refresh() async {
    if (_running || _disposed) return;
    _running = true;
    _timer?.cancel();
    _timer = null;
    try {
      await _onRefresh();
      _failures = 0;
    } catch (_) {
      _failures = math.min(_failures + 1, 4);
    } finally {
      _running = false;
      if (_started) _schedule(_nextInterval);
    }
  }

  Duration get _baseInterval => !_activeAlerts
      ? idleInterval
      : _live
      ? liveInterval
      : activeInterval;

  Duration get _nextInterval {
    if (_failures == 0) return _baseInterval;
    final multiplier = 1 << (_failures - 1);
    final milliseconds = math.min(_baseInterval.inMilliseconds * multiplier, maximumBackoff.inMilliseconds);
    return Duration(milliseconds: milliseconds);
  }

  void _schedule(Duration delay) {
    if (_disposed || !_started || _running) return;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(refresh()));
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}
