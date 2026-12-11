import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One shared animation clock for every visible [EventBackground].
///
/// A single [Ticker] runs only while at least one background asks for it, is
/// throttled to the requested frame rate, and is muted whenever the app is not
/// in the foreground — so there is no per-card controller and no work in the
/// background.
class BackgroundClock extends ChangeNotifier with WidgetsBindingObserver {
  BackgroundClock();

  static final instance = BackgroundClock();

  Ticker? _ticker;
  final _fps = <int>[];
  Duration _lastEmit = Duration.zero;
  double _seconds = 0;
  double _offset = 0;
  bool _observing = false;

  /// Seconds since the clock started; the only input of the painters.
  double get seconds => _seconds;
  int get listeners => _fps.length;
  bool get running => _ticker?.isActive ?? false;
  bool get muted => _ticker?.muted ?? false;

  /// Registers a consumer wanting [fps] frames per second.
  void acquire(int fps) {
    _fps.add(fps);
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    _ticker ??= Ticker(_onTick);
    if (!_ticker!.isActive) {
      _lastEmit = Duration.zero;
      _offset = _seconds;
      _ticker!.start();
    }
    _syncLifecycle();
  }

  void release(int fps) {
    _fps.remove(fps);
    if (_fps.isEmpty) {
      _ticker?.stop();
      if (_observing) {
        WidgetsBinding.instance.removeObserver(this);
        _observing = false;
      }
    }
  }

  int get _maxFps => _fps.isEmpty ? 30 : _fps.reduce((a, b) => a > b ? a : b);

  void _onTick(Duration elapsed) {
    final step = Duration(microseconds: 1000000 ~/ _maxFps);
    if (elapsed - _lastEmit < step) return;
    _lastEmit = elapsed;
    _seconds = _offset + elapsed.inMicroseconds / 1e6;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncLifecycle();

  void _syncLifecycle() {
    final state = WidgetsBinding.instance.lifecycleState;
    final foreground = state == null || state == AppLifecycleState.resumed;
    _ticker?.muted = !foreground;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
