// Pigeon input for the comfort signals Flutter does not give (SOP R11.57):
// iOS Reduce Transparency, Low Power Mode (Battery Saver on Android) and the
// phone's thermal state. Regenerate after any change, from packages/threefold_ui:
//
//   dart run pigeon --input pigeons/comfort_signals.dart && dart format lib
//
// The generated Dart, Swift and Kotlin files are checked in.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/comfort_signals.g.dart',
    dartPackageName: 'threefold_ui',
    kotlinOut: 'android/src/main/kotlin/co/threefoldstudio/threefold_ui/ComfortSignals.g.kt',
    kotlinOptions: KotlinOptions(package: 'co.threefoldstudio.threefold_ui'),
    swiftOut: 'ios/threefold_ui/Sources/threefold_ui/ComfortSignals.g.swift',
  ),
)
/// How hot the phone is, in iOS's four steps. Android's seven thermal
/// statuses are folded into these on the Android side.
enum ThermalLevel { nominal, fair, serious, critical }

/// One reading of every signal.
class ComfortReading {
  ComfortReading({
    required this.reduceTransparency,
    required this.lowPowerMode,
    required this.thermal,
  });

  /// iOS Reduce Transparency. Always false on Android, which has no such
  /// setting.
  bool reduceTransparency;

  /// iOS Low Power Mode or Android Battery Saver.
  bool lowPowerMode;

  ThermalLevel thermal;
}

/// Dart asks the phone for the current reading.
@HostApi()
abstract class ComfortSignalsHostApi {
  ComfortReading read();
}

/// The phone tells Dart whenever any signal changes. Callback style, so the
/// Kotlin side needs no coroutines library.
@FlutterApi()
abstract class ComfortSignalsFlutterApi {
  @asyncCallback
  void changed(ComfortReading reading);
}
