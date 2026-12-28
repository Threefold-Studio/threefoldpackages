// Pigeon input for the iPhone Duo window placement (SOP R11.65): whether the
// app is on an iPhone Duo display, and which side of the screen its window
// is on in split screen. Regenerate after any change, from
// packages/threefold_ui:
//
//   dart run pigeon --input pigeons/duo_window.dart && dart format lib
//
// The generated Dart and Swift files are checked in. There is no Android
// side: Android keeps the bottom bar (R11.65), and Dart reads "not a Duo"
// when the platform side is missing.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/duo_window.g.dart',
    dartPackageName: 'threefold_ui',
    swiftOut: 'ios/threefold_ui/Sources/threefold_ui/DuoWindow.g.swift',
    // ComfortSignals.g.swift already defines PigeonError in this module.
    swiftOptions: SwiftOptions(errorClassName: 'DuoWindowPigeonError'),
  ),
)
/// Where the app's navigation rail goes on an iPhone Duo display (R11.65).
/// [full] means the app has the whole screen: the rail is on the left.
enum NavSide { full, left, right }

/// One reading of the window's placement.
class DuoReading {
  DuoReading({required this.duoDisplay, required this.side});

  /// The screen's shorter side is 460 points or more: an iPhone Duo display
  /// (466 outer, 669 inner; every other iPhone is 440 or less).
  bool duoDisplay;

  /// Which side of the screen the app's window is on.
  NavSide side;
}

/// Dart asks the phone for the current reading.
@HostApi()
abstract class DuoWindowHostApi {
  DuoReading read();
}

/// The phone tells Dart whenever the window's scene geometry changes.
@FlutterApi()
abstract class DuoWindowFlutterApi {
  @asyncCallback
  void changed(DuoReading reading);
}
