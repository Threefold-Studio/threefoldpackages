# Changelog

## 0.3.0

The comfort signals Flutter does not give (SOP R11.37, R11.41, R11.57). threefold_ui is now a Flutter plugin with an iOS (Swift) and Android (Kotlin) side, generated with `pigeon` from `pigeons/comfort_signals.dart`. Apps need no setup beyond `flutter pub get`; nothing is asked of the person and no permission is needed.

- `DeviceComfort`: reads iOS Reduce Transparency, Low Power Mode (Android Battery Saver) and the thermal state when started, whenever the phone reports a change, and when the app returns to the foreground. Android has no Reduce Transparency setting, so it always reads false there; Android before 10 (API 29) always reads a nominal thermal state. Every signal stays off on other platforms and in widget tests. `DeviceComfort.fixed` and `debugSetValue` drive tests and previews without the platform.
- `Comfort` and `Comfort.of`: put the app's `DeviceComfort` in the tree; `Comfort.of(context)` returns `ComfortSignals` with the phone signals plus Reduce Motion (through `Motion.enabled`) and Increase Contrast from `MediaQuery`.
- `ComfortSignals`: `preferSimpleEffects` (Reduce Motion, Reduce Transparency, Low Power Mode or a hot phone: every glass, blur, shader, particle, 3D and video effect uses its solid or still version), `preferSolidSurfaces` (the same plus Increase Contrast, R11.58), `hot` (thermal serious or critical) and each flag on its own. `ThermalLevel` has iOS's four steps; Android's seven statuses are folded into them.
- Minimum raised to Flutter 3.41 (Dart 3.11): the iOS Swift package depends on `FlutterFramework`, which Flutter 3.41 introduced. Apps on an older Flutter stay on v0.2.0.
- New dependency: `meta` (ships with the Flutter SDK). The iOS side needs iOS 15 or later and supports both Swift Package Manager and CocoaPods; the Android side needs API 24 or later.

## 0.2.0

Motion and feel helpers for the app toolkit (SOP R11.53, R11.54, R11.57). Built on the widgets and services layers only, so they need neither Material nor material_ui.

- `MotionTokens` and `Motion`: an app's durations, stagger and curves defined once; `Motion.of` hands out `MotionTokens.still` under Reduce Motion (iOS Reduce Motion, Android Remove animations) and asserts the 300 ms task limit (R11.27); `Motion.enabled` and `Motion.gate` are the one Reduce Motion gate for packages that do not follow it themselves.
- `Feel`, `FeelEvent`, `FeelHaptic`, `FeelTokens` (`full`, `gentle`, `informational`), `FeelSettings` and `FeelSoundPlayer`: haptics and UI sounds through one service keyed by named events, with the Sounds and Haptics switches and a way to hold haptics silent while the camera, microphone or a riding screen is in use. Sounds play through a player the app supplies, so the package has no audio dependency.

## 0.1.0

First release (SOP Appendix C, Sections 5, 11 and 13).

- `DevBanner` and `devBannerBuilder`: the orange DEV ribbon for `MaterialApp.builder`, with a custom message such as "DEV: FREE".
- `DevTile`, `DevSectionHeader`, `DevBadge`, `devLabel`, `kDevOrange`: the one look for every dev control.
- `GloveButton` (filled, outlined or text, at least 60 by 60, required semantic label), `GloveIconButton` (60) and `LabeledIconButton` (48).
- `PermissionExplainer` and `PermissionExplainerScreen`: headline, reason, 60 point button, Open Settings when denied forever, optional Not Now; never calls an OS API.
- `EmptyState`, `LoadingState`, `ErrorState`, `StaleBanner`: shared async states with text and colours from the app.
