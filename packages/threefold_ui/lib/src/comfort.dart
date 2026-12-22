// The comfort signals Flutter does not give (SOP R11.37, R11.41, R11.57):
// iOS Reduce Transparency, Low Power Mode (Battery Saver on Android) and a hot
// phone, read through pigeon, plus the one question every rich effect asks:
// should I fall back to my solid or still version?
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'comfort_signals.g.dart';
import 'motion.dart';

/// One reading of the comfort signals.
///
/// [DeviceComfort] fills in the three phone signals. [Comfort.of] adds the
/// two Flutter already gives, Reduce Motion and Increase Contrast, from
/// `MediaQuery`.
@immutable
class ComfortSignals {
  const ComfortSignals({
    this.reduceTransparency = false,
    this.lowPowerMode = false,
    this.thermal = ThermalLevel.nominal,
    this.reduceMotion = false,
    this.highContrast = false,
  });

  /// Every signal off: what unsupported platforms and tests see.
  static const ComfortSignals none = ComfortSignals();

  /// iOS Reduce Transparency. Always false on Android, which has no such
  /// setting, and on every other platform.
  final bool reduceTransparency;

  /// iOS Low Power Mode or Android Battery Saver.
  final bool lowPowerMode;

  /// How hot the phone is. Android's thermal statuses are folded into iOS's
  /// four steps: none is nominal, light and moderate are fair, severe is
  /// serious, and critical, emergency and shutdown are critical. Android
  /// before 10 (API 29) always reads nominal.
  final ThermalLevel thermal;

  /// iOS Reduce Motion or Android Remove animations, as [Motion.enabled]
  /// reads it. Only [Comfort.of] fills this in.
  final bool reduceMotion;

  /// iOS Increase Contrast or Android high contrast text
  /// (`MediaQuery.highContrastOf`). Only [Comfort.of] fills this in.
  final bool highContrast;

  /// The phone is hot: thermal state serious or critical. Apple and Android
  /// both ask apps to cut graphics work from this point.
  bool get hot => thermal.index >= ThermalLevel.serious.index;

  /// True when any rich effect (glass, blur, shader, particles, 3D, looping
  /// video) should use its solid or still version: Reduce Motion, Reduce
  /// Transparency, Low Power Mode or a hot phone (SOP R11.37, R11.41,
  /// R11.57).
  bool get preferSimpleEffects =>
      reduceMotion || reduceTransparency || lowPowerMode || hot;

  /// True when glass, glows and gradient backgrounds should give way to
  /// solid surfaces: [preferSimpleEffects] or Increase Contrast (SOP
  /// R11.37, R11.58).
  bool get preferSolidSurfaces => preferSimpleEffects || highContrast;

  ComfortSignals copyWith({
    bool? reduceTransparency,
    bool? lowPowerMode,
    ThermalLevel? thermal,
    bool? reduceMotion,
    bool? highContrast,
  }) =>
      ComfortSignals(
        reduceTransparency: reduceTransparency ?? this.reduceTransparency,
        lowPowerMode: lowPowerMode ?? this.lowPowerMode,
        thermal: thermal ?? this.thermal,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        highContrast: highContrast ?? this.highContrast,
      );

  @override
  bool operator ==(Object other) =>
      other is ComfortSignals &&
      other.reduceTransparency == reduceTransparency &&
      other.lowPowerMode == lowPowerMode &&
      other.thermal == thermal &&
      other.reduceMotion == reduceMotion &&
      other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(
      reduceTransparency, lowPowerMode, thermal, reduceMotion, highContrast);

  @override
  String toString() => 'ComfortSignals(reduceTransparency: '
      '$reduceTransparency, lowPowerMode: $lowPowerMode, thermal: '
      '${thermal.name}, reduceMotion: $reduceMotion, highContrast: '
      '$highContrast)';
}

/// Watches the phone's comfort signals: one per app, created at start and
/// put in the tree with [Comfort].
///
/// ```dart
/// WidgetsFlutterBinding.ensureInitialized();
/// final comfort = DeviceComfort()..start();
/// runApp(Comfort(comfort: comfort, child: const App()));
/// ```
///
/// On iOS and Android it reads the signals when started, again whenever the
/// phone reports a change, and again when the app comes back to the
/// foreground. Everywhere else, and when the platform side cannot be
/// reached (widget tests), every signal stays off.
class DeviceComfort extends ChangeNotifier {
  /// Reads the real phone. [binaryMessenger] is for tests.
  DeviceComfort({BinaryMessenger? binaryMessenger})
      : _messenger = binaryMessenger,
        _fixed = false,
        _value = ComfortSignals.none;

  /// Never touches the platform: for tests, previews and widgetbook. Change
  /// the value with [debugSetValue].
  DeviceComfort.fixed([ComfortSignals value = ComfortSignals.none])
      : _messenger = null,
        _fixed = true,
        _value = _phoneOnly(value);

  final BinaryMessenger? _messenger;
  final bool _fixed;
  ComfortSignals _value;
  bool _started = false;
  bool _disposed = false;
  int _changes = 0;
  AppLifecycleListener? _lifecycle;
  _Listener? _listener;

  /// The three phone signals. [ComfortSignals.reduceMotion] and
  /// [ComfortSignals.highContrast] are always false here; [Comfort.of] adds
  /// them.
  ComfortSignals get value => _value;

  /// True on iOS and Android, where the platform side exists. Overridable
  /// in tests with `debugDefaultTargetPlatformOverride`.
  static bool get platformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Starts listening and reads the current signals. Safe to call more than
  /// once; does nothing for [DeviceComfort.fixed] or on an unsupported
  /// platform.
  Future<void> start() async {
    if (_started || _fixed || _disposed || !platformSupported) return;
    _started = true;
    final listener = _Listener(this);
    _listener = listener;
    ComfortSignalsFlutterApi.setUp(listener, binaryMessenger: _messenger);
    _lifecycle = AppLifecycleListener(onResume: refresh);
    await refresh();
  }

  /// Reads the signals again. A change the phone reports while this read is
  /// on its way wins over the read.
  Future<void> refresh() async {
    if (!_started || _disposed) return;
    final before = _changes;
    final ComfortReading reading;
    try {
      reading = await ComfortSignalsHostApi(binaryMessenger: _messenger).read();
    } on PlatformException {
      return; // Platform side missing: keep every signal off.
    } on MissingPluginException {
      return;
    }
    if (_changes == before) _apply(reading);
  }

  /// Sets the value of a [DeviceComfort.fixed], as a test or preview would.
  void debugSetValue(ComfortSignals value) {
    assert(_fixed, 'debugSetValue is only for DeviceComfort.fixed');
    _set(_phoneOnly(value));
  }

  void _changed(ComfortReading reading) {
    _changes++;
    _apply(reading);
  }

  void _apply(ComfortReading reading) => _set(ComfortSignals(
        reduceTransparency: reading.reduceTransparency,
        lowPowerMode: reading.lowPowerMode,
        thermal: reading.thermal,
      ));

  void _set(ComfortSignals value) {
    if (_disposed || value == _value) return;
    _value = value;
    notifyListeners();
  }

  static ComfortSignals _phoneOnly(ComfortSignals value) =>
      value.copyWith(reduceMotion: false, highContrast: false);

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    if (_listener != null) {
      ComfortSignalsFlutterApi.setUp(null, binaryMessenger: _messenger);
    }
    super.dispose();
  }
}

class _Listener implements ComfortSignalsFlutterApi {
  _Listener(this._owner);

  final DeviceComfort _owner;

  @override
  Future<void> changed(ComfortReading reading) async =>
      _owner._changed(reading);
}

/// Puts the app's [DeviceComfort] in the tree, usually once above the
/// app's router, beside [Motion]. Widgets below rebuild when a signal
/// changes.
///
/// Every glass, blur, shader, particle, 3D and looping video effect asks
/// [Comfort.of] and uses its solid or still version when
/// [ComfortSignals.preferSimpleEffects] is true (SOP R11.37, R11.41,
/// R11.57):
///
/// ```dart
/// Comfort.of(context).preferSimpleEffects ? solidCard : glassCard
/// ```
class Comfort extends InheritedNotifier<DeviceComfort> {
  const Comfort({
    super.key,
    required DeviceComfort comfort,
    required super.child,
  }) : super(notifier: comfort);

  /// Every comfort signal for this spot in the tree: the phone signals from
  /// the nearest [Comfort] (all off when there is none) plus Reduce Motion
  /// and Increase Contrast from `MediaQuery`.
  static ComfortSignals of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<Comfort>();
    final phone = scope?.notifier?.value ?? ComfortSignals.none;
    return phone.copyWith(
      reduceMotion: !Motion.enabled(context),
      highContrast: MediaQuery.maybeHighContrastOf(context) ?? false,
    );
  }
}
