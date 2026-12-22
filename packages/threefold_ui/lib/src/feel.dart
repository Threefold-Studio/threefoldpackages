// The Feel service: haptics and UI sounds through one place, keyed by named
// events (SOP R11.54). It plays sounds through a player the app supplies, so
// this package needs no audio dependency.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The studio's feel events (SOP R11.54).
enum FeelEvent {
  selection,
  toggle,
  snap,
  success,
  warning,
  error,
  celebrate,
  signature,
}

/// The haptics an event can play, each mapped to Flutter's
/// `HapticFeedback`, which follows each platform's meaning.
enum FeelHaptic {
  none,
  selection,
  light,
  medium,
  heavy,
  success,
  warning,
  error,
}

/// An app's feel: which haptic and which sound each event plays (SOP
/// R11.54). Defined once beside the app's other tokens, so a second feel
/// swaps the tokens and nothing else.
@immutable
class FeelTokens {
  const FeelTokens({this.haptics = full, this.sounds = const {}});

  /// The full set: Playful, Bold, Retro and Cinematic apps.
  static const Map<FeelEvent, FeelHaptic> full = {
    FeelEvent.selection: FeelHaptic.selection,
    FeelEvent.toggle: FeelHaptic.selection,
    FeelEvent.snap: FeelHaptic.light,
    FeelEvent.success: FeelHaptic.success,
    FeelEvent.warning: FeelHaptic.warning,
    FeelEvent.error: FeelHaptic.error,
    FeelEvent.celebrate: FeelHaptic.heavy,
    FeelEvent.signature: FeelHaptic.heavy,
  };

  /// Elegant and Calm apps: selection and success only, always light.
  static const Map<FeelEvent, FeelHaptic> gentle = {
    FeelEvent.selection: FeelHaptic.selection,
    FeelEvent.toggle: FeelHaptic.selection,
    FeelEvent.success: FeelHaptic.light,
  };

  /// Informational, Technical, Editorial and Organic apps: selection,
  /// success and error.
  static const Map<FeelEvent, FeelHaptic> informational = {
    FeelEvent.selection: FeelHaptic.selection,
    FeelEvent.toggle: FeelHaptic.selection,
    FeelEvent.success: FeelHaptic.success,
    FeelEvent.error: FeelHaptic.error,
  };

  /// Event to haptic. Events left out play no haptic.
  final Map<FeelEvent, FeelHaptic> haptics;

  /// Event to the app's own sound id, handed to its [FeelSoundPlayer].
  /// Events left out play no sound.
  final Map<FeelEvent, String> sounds;

  FeelHaptic hapticFor(FeelEvent event) => haptics[event] ?? FeelHaptic.none;
}

/// Plays one of the app's UI sounds. The app implements it with its audio
/// engine (flutter_soloud with audio_session in the iOS Ambient category,
/// SOP R11.54).
abstract interface class FeelSoundPlayer {
  Future<void> play(String sound);
}

/// The Sounds and Haptics switches from Settings (SOP R11.54). The app
/// loads the saved values, passes them in, and saves them when this
/// notifies.
class FeelSettings extends ChangeNotifier {
  // Private named formals (Dart 3.12): callers still pass `sounds:` and
  // `haptics:`.
  FeelSettings({this._sounds = false, this._haptics = true});

  bool _sounds;
  bool _haptics;

  bool get sounds => _sounds;
  bool get haptics => _haptics;

  set sounds(bool value) {
    if (value == _sounds) return;
    _sounds = value;
    notifyListeners();
  }

  set haptics(bool value) {
    if (value == _haptics) return;
    _haptics = value;
    notifyListeners();
  }
}

/// The one place an app plays haptics and UI sounds (SOP R11.54). Widgets
/// call [play] with a [FeelEvent]; nothing else calls `HapticFeedback` or
/// an audio player.
class Feel {
  Feel({
    required this.settings,
    this.tokens = const FeelTokens(),
    this.player,
    this.hapticsBlocked,
  });

  final FeelSettings settings;
  final FeelTokens tokens;
  final FeelSoundPlayer? player;

  /// Returns true while haptics must stay silent: the camera or microphone
  /// is in use, or a riding or driving screen is showing (SOP R11.54).
  final bool Function()? hapticsBlocked;

  Future<void> play(FeelEvent event) async {
    if (settings.haptics && !(hapticsBlocked?.call() ?? false)) {
      await _haptic(tokens.hapticFor(event));
    }
    final sound = tokens.sounds[event];
    final soundPlayer = player;
    if (sound != null && settings.sounds && soundPlayer != null) {
      await soundPlayer.play(sound);
    }
  }

  static Future<void> _haptic(FeelHaptic haptic) => switch (haptic) {
    FeelHaptic.none => Future<void>.value(),
    FeelHaptic.selection => HapticFeedback.selectionClick(),
    FeelHaptic.light => HapticFeedback.lightImpact(),
    FeelHaptic.medium => HapticFeedback.mediumImpact(),
    FeelHaptic.heavy => HapticFeedback.heavyImpact(),
    FeelHaptic.success => HapticFeedback.successNotification(),
    FeelHaptic.warning => HapticFeedback.warningNotification(),
    FeelHaptic.error => HapticFeedback.errorNotification(),
  };
}
