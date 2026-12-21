# Changelog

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
