# threefold_ui

Shared Flutter widgets for Threefold Studio apps: the DEV ribbon and Dev controls (SOP Section 5), glove-size buttons and labelled icon buttons (Section 11), the permission explainer (R11.11, R13.4), and empty, loading, error and stale states (R11.10).

No brand is baked in. Every string and colour comes from the app; colours left out fall back to the app's `Theme`. The one fixed colour is the dev orange, which by design no app palette uses.

Works with Flutter 3.47 or later (Dart 3.13 or later) and is built on `package:material_ui` (SOP R1.5), so the app must use `material_ui` too: its `MaterialApp`, `Scaffold` and `Theme`. Apps not ready for that stay on v0.3.0 (Flutter 3.41 or later, `package:flutter/material.dart`). It depends on Flutter, `material_ui` and `meta` (which ships with Flutter). Since 0.3.0 it is a Flutter plugin: the comfort signals have a small iOS side (iOS 15 or later) and Android side (API 24 or later), and apps need no setup for them.

## Add it

```yaml
dependencies:
  threefold_ui:
    git:
      url: https://github.com/Threefold-Studio/threefoldpackages.git
      path: packages/threefold_ui
      ref: v1.0.0
```

Always pin a tag, never a branch.

```dart
import 'package:threefold_ui/threefold_ui.dart';
```

## Dev ribbon and Dev controls (R5.3, R5.4, R5.8)

Pass the app's own compile-time flag. Because `Env.devTools` is a `const`, the compiler drops dev blocks from a store build.

```dart
MaterialApp(
  builder: devBannerBuilder(
    enabled: Env.devTools,
    message: proMode == ProMode.forceFree ? 'DEV: FREE' : 'DEV',
  ),
  ...
);
```

To chain another builder (a text scale clamp, for example), pass it as `inner:`.

On the Developer screen:

```dart
const DevSectionHeader(), // "Developer: not in the store app"
DevTile(
  label: 'Add 500 coins', // shown as "Add 500 coins (Dev)"
  subtitle: 'This phone only',
  onTap: player.addCoinsForDev,
),
DevTile(
  label: 'Time travel',
  subtitle: DevClock.describe(), // from threefold_kit
  onTap: () => DevClock.advanceForDev(const Duration(days: 1)),
),
```

For the rare dev control that must sit on the screen it tests, put a `DevBadge()` beside it.

## Glove buttons (R11.5, R11.6)

```dart
GloveButton(
  label: 'Start Ride',
  semanticLabel: 'Start the ride',
  icon: Icons.play_arrow,
  onPressed: start,
  backgroundColor: AppColors.green,
  foregroundColor: AppColors.blue,
  expand: true,
);

GloveIconButton(
  icon: Icons.navigation,
  semanticLabel: 'Recenter map',
  onPressed: recenter,
);

LabeledIconButton( // 48 point version for everyday screens
  icon: Icons.close,
  semanticLabel: 'Close',
  onPressed: close,
);
```

The label is a required argument, so no icon button can ship without one. `GloveButton` asserts a minimum of 60 points and `LabeledIconButton` of 48. `variant:` picks filled, outlined or text.

## Permission explainer (R11.11, R13.4, R13.5)

Show it at a moment of value, never on first launch. It only calls back; the app asks the OS, opens Settings and records the snooze.

```dart
PermissionExplainerScreen(
  explainer: PermissionExplainer(
    headline: 'Turn on notifications',
    reason: 'We tell you the moment the PTO posts something urgent.',
    allowLabel: 'Turn On Notifications',
    onAllow: notifications.requestPermission,
    deniedForever: status.isPermanentlyDenied,
    deniedMessage: 'Notifications are off for this app in Settings.',
    onOpenSettings: openAppSettings,
    notNowLabel: 'Not Now',
    onNotNow: () => prefs.snoozeNotificationAsk(const Duration(days: 30)),
    leading: Image.asset('assets/images/logo.png', width: 160),
  ),
);
```

When `deniedForever` is true the main button reads "Open Settings" (change it with `openSettingsLabel`) and calls `onOpenSettings`.

## States (R11.10)

```dart
const LoadingState(semanticLabel: 'Loading the calendar');

EmptyState(
  icon: Icons.inbox_outlined,
  title: 'Nothing posted yet',
  message: 'The PTO has not posted anything in the last 7 days.',
  action: GloveButton(label: 'Show Older', semanticLabel: 'Show older posts', onPressed: showOlder),
);

ErrorState(
  title: 'No connection',
  message: 'We could not check for new posts. Try again in a minute.',
  retryLabel: 'Try Again',
  onRetry: refresh,
  retryMinSize: kGloveTap, // in glove apps
);

StaleBanner(
  message: 'Offline. Last updated ${formatAge(savedAt, now: AppClock.now())}.',
  retryLabel: 'Retry',
  onRetry: refresh,
);
```

Icons are decorative and hidden from screen readers; titles are marked as headers; error and stale text is a live region so a screen reader announces it.

## The Material import

Flutter 3.47 deprecated `package:flutter/material.dart` in favour of `package:material_ui`. Since 1.0.0 every widget here imports `material_ui`, the same library the app uses (SOP R1.5). The two libraries are separate: a `material_ui` `Scaffold` gives a `material_ui` `Material` and `Theme`, which a `flutter/material` widget cannot see. Before 1.0.0, `DevTile` threw "No Material widget found" inside a `material_ui` app and the buttons ignored the app's `material_ui` theme. An app that still imports `package:flutter/material.dart` stays on v0.3.0 until it moves.


## Motion (R11.27, R11.28, R11.53, R11.57)

Put the app's motion settings above its router once. Every animation reads its durations from `Motion.of(context)`, which hands out zero durations when the person asked for less motion.

```dart
Motion(
  tokens: const MotionTokens(standard: Duration(milliseconds: 220)),
  child: app,
)

AnimatedContainer(duration: Motion.of(context).standard, curve: Motion.of(context).curve, ...)
```

Packages that do not follow Reduce Motion themselves (flutter_animate, motor, lottie, rive, confetti) go through the one gate:

```dart
Motion.gate(context, child: card, animate: (c) => c.animate().fadeIn())
```

## Feel: haptics and sounds (R11.54)

One `Feel` per app, created at start with the saved Sounds and Haptics switches. Widgets call `feel.play(FeelEvent.success)`; nothing else calls `HapticFeedback` or an audio player.

```dart
final settings = FeelSettings(sounds: savedSounds, haptics: savedHaptics)
  ..addListener(saveFeelSwitches);
final feel = Feel(
  settings: settings,
  tokens: const FeelTokens(
    haptics: FeelTokens.full, // or gentle, or informational (R11.54 table)
    sounds: {FeelEvent.success: 'chime', FeelEvent.celebrate: 'fanfare'},
  ),
  player: AppSoundPlayer(), // the app's flutter_soloud player, Ambient category
  hapticsBlocked: () => cameraInUse,
);
```

## Comfort signals (R11.37, R11.41, R11.57, R11.58)

Flutter has no flag for iOS Reduce Transparency, Low Power Mode or a hot phone. `DeviceComfort` reads them on iOS and Android (through `pigeon`) and `Comfort.of` adds Reduce Motion and Increase Contrast from `MediaQuery`. Create one at start and put it above the app's router, beside `Motion`:

```dart
WidgetsFlutterBinding.ensureInitialized();
final comfort = DeviceComfort()..start();
runApp(Comfort(comfort: comfort, child: const App()));
```

Every glass, blur, shader, particle, 3D and looping video effect asks one question and falls back to its solid or still version:

```dart
final c = Comfort.of(context);
c.preferSimpleEffects ? SolidCard(child: body) : GlassCard(child: body)
```

| Getter | True when |
|---|---|
| `preferSimpleEffects` | Reduce Motion, Reduce Transparency, Low Power Mode (Android Battery Saver) or a hot phone |
| `preferSolidSurfaces` | `preferSimpleEffects`, or Increase Contrast (glass and glows give way to solid surfaces, R11.58) |
| `hot` | Thermal state serious or critical |
| `reduceTransparency`, `lowPowerMode`, `thermal`, `reduceMotion`, `highContrast` | Each signal on its own |

Platform notes: Android has no Reduce Transparency setting, so it is always false there. Android's thermal statuses are folded into iOS's four steps (none is nominal; light and moderate are fair; severe is serious; critical and above are critical), and Android before 10 always reads nominal. On the web, desktop and in widget tests every signal is off.

In tests and previews, use a fixed value that never touches the platform:

```dart
final comfort = DeviceComfort.fixed(const ComfortSignals(lowPowerMode: true));
await tester.pumpWidget(Comfort(comfort: comfort, child: const GlassCard()));
comfort.debugSetValue(ComfortSignals.none); // and pump again
```

## Development

```sh
flutter pub get
dart format .
flutter analyze
flutter test
```

Widget tests check sizes, semantics labels and Flutter's tap target, labelled tap target and text contrast guidelines.

The comfort signals' iOS and Android code is generated by `pigeon` from `pigeons/comfort_signals.dart`. After changing that file:

```sh
dart run pigeon --input pigeons/comfort_signals.dart && dart format lib
```

The generated `lib/src/comfort_signals.g.dart`, `ios/threefold_ui/Sources/threefold_ui/ComfortSignals.g.swift` and `android/src/main/kotlin/co/threefoldstudio/threefold_ui/ComfortSignals.g.kt` are checked in. The hand-written sides are `ThreefoldUiPlugin.swift` and `ThreefoldUiPlugin.kt`.
