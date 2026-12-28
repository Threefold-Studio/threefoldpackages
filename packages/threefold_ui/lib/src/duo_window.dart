// The iPhone Duo window placement (SOP R11.65): whether the app is on an
// iPhone Duo display, and which side of the screen its window is on in split
// screen, read through pigeon. The navigation rail follows it: on the left
// by default, on the app's outer edge in split screen.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'duo_window.g.dart';

export 'duo_window.g.dart' show NavSide;

/// One reading of the window's placement.
@immutable
class DuoPlacement {
  const DuoPlacement({this.isDuo = false, this.side = NavSide.full});

  /// Not an iPhone Duo display: what Android, other iPhones, other platforms
  /// and tests see. The app keeps its bottom bar.
  static const DuoPlacement none = DuoPlacement();

  /// The app is on an iPhone Duo display, outer or inner (R11.65): its
  /// navigation bar is a side rail.
  final bool isDuo;

  /// Which side of the screen the app's window is on. [NavSide.full] when
  /// it has the whole screen.
  final NavSide side;

  /// The rail goes on the right only on an iPhone Duo display, when the app
  /// is on the right side of split screen. Everywhere else it is on the
  /// left.
  bool get railOnRight => isDuo && side == NavSide.right;

  @override
  bool operator ==(Object other) =>
      other is DuoPlacement && other.isDuo == isDuo && other.side == side;

  @override
  int get hashCode => Object.hash(isDuo, side);

  @override
  String toString() => 'DuoPlacement(isDuo: $isDuo, side: ${side.name})';
}

/// Watches the window's placement: one per app, created at start and put in
/// the tree with [DuoScope].
///
/// ```dart
/// WidgetsFlutterBinding.ensureInitialized();
/// final duo = DuoWindow()..start();
/// runApp(DuoScope(window: duo, child: const App()));
/// ```
///
/// On iOS it reads the placement when started, whenever the phone reports a
/// change to the window's scene, whenever the window's size changes, and
/// when the app comes back to the foreground. Everywhere else, and when the
/// platform side cannot be reached (widget tests), it reads
/// [DuoPlacement.none].
class DuoWindow extends ChangeNotifier with WidgetsBindingObserver {
  /// Reads the real phone. [binaryMessenger] is for tests.
  DuoWindow({BinaryMessenger? binaryMessenger})
    : _messenger = binaryMessenger,
      _fixed = false,
      _value = DuoPlacement.none;

  /// Never touches the platform: for tests and previews. Change the value
  /// with [debugSetValue].
  DuoWindow.fixed([DuoPlacement value = DuoPlacement.none])
    : _messenger = null,
      _fixed = true,
      _value = value;

  final BinaryMessenger? _messenger;
  final bool _fixed;
  DuoPlacement _value;
  bool _started = false;
  bool _disposed = false;
  int _changes = 0;
  AppLifecycleListener? _lifecycle;
  _DuoListener? _listener;

  DuoPlacement get value => _value;

  /// True on iOS, where the platform side exists. Overridable in tests with
  /// `debugDefaultTargetPlatformOverride`.
  static bool get platformSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Starts listening and reads the current placement. Safe to call more
  /// than once; does nothing for [DuoWindow.fixed] or on an unsupported
  /// platform.
  Future<void> start() async {
    if (_started || _fixed || _disposed || !platformSupported) return;
    _started = true;
    final listener = _DuoListener(this);
    _listener = listener;
    DuoWindowFlutterApi.setUp(listener, binaryMessenger: _messenger);
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(onResume: refresh);
    await refresh();
  }

  /// Reads the placement again. A change the phone reports while this read
  /// is on its way wins over the read.
  Future<void> refresh() async {
    if (!_started || _disposed) return;
    final before = _changes;
    final DuoReading reading;
    try {
      reading = await DuoWindowHostApi(binaryMessenger: _messenger).read();
    } on PlatformException {
      return; // Platform side missing: keep DuoPlacement.none.
    } on MissingPluginException {
      return;
    }
    if (_changes == before) _apply(reading);
  }

  /// The window changed size: opening or closing the phone, or entering or
  /// leaving split screen.
  @override
  void didChangeMetrics() {
    refresh();
  }

  /// Sets the value of a [DuoWindow.fixed], as a test or preview would.
  void debugSetValue(DuoPlacement value) {
    assert(_fixed, 'debugSetValue is only for DuoWindow.fixed');
    _set(value);
  }

  void _changed(DuoReading reading) {
    _changes++;
    _apply(reading);
  }

  void _apply(DuoReading reading) =>
      _set(DuoPlacement(isDuo: reading.duoDisplay, side: reading.side));

  void _set(DuoPlacement value) {
    if (_disposed || value == _value) return;
    _value = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    if (_started) WidgetsBinding.instance.removeObserver(this);
    if (_listener != null) {
      DuoWindowFlutterApi.setUp(null, binaryMessenger: _messenger);
    }
    super.dispose();
  }
}

class _DuoListener implements DuoWindowFlutterApi {
  _DuoListener(this._owner);

  final DuoWindow _owner;

  @override
  Future<void> changed(DuoReading reading) async => _owner._changed(reading);
}

/// Puts the app's [DuoWindow] in the tree, once above the app's router.
/// Widgets below rebuild when the placement changes.
class DuoScope extends InheritedNotifier<DuoWindow> {
  const DuoScope({super.key, required DuoWindow window, required super.child})
    : super(notifier: window);

  /// The placement for this spot in the tree: [DuoPlacement.none] when there
  /// is no [DuoScope] above it.
  static DuoPlacement of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DuoScope>()?.notifier?.value ??
      DuoPlacement.none;
}
