// Motion settings and the one Reduce Motion gate (SOP R11.27, R11.28,
// R11.53, R11.57). Built on the widgets layer only, so it needs neither
// Material nor material_ui.
import 'package:flutter/widgets.dart';

/// An app's motion personality: its durations, stagger and curves, defined
/// once so every screen moves the same way (SOP R11.28, R11.29).
///
/// Durations that stand between the person and their task stay at 300 ms or
/// less (SOP R11.27). Under Reduce Motion, [Motion.of] hands out [still].
@immutable
class MotionTokens {
  const MotionTokens({
    this.quick = const Duration(milliseconds: 150),
    this.standard = const Duration(milliseconds: 250),
    this.emphasis = const Duration(milliseconds: 300),
    this.stagger = const Duration(milliseconds: 40),
    this.curve = Curves.easeOutCubic,
    this.enterCurve = Curves.easeOut,
    this.exitCurve = Curves.easeIn,
  });

  static const Duration _taskLimit = Duration(milliseconds: 300);

  /// Every duration zero: the still version used under Reduce Motion.
  static const MotionTokens still = MotionTokens(
    quick: Duration.zero,
    standard: Duration.zero,
    emphasis: Duration.zero,
    stagger: Duration.zero,
  );

  /// Small changes: a pressed state, an icon swap.
  final Duration quick;

  /// Most changes: a card resizing, content swapping in place.
  final Duration standard;

  /// The longest motion that stands between the person and their task:
  /// a screen change, a sheet opening.
  final Duration emphasis;

  /// Delay between list items arriving on first view (SOP R11.28).
  final Duration stagger;

  final Curve curve;
  final Curve enterCurve;
  final Curve exitCurve;

  /// True when quick, standard and emphasis are all 300 ms or less
  /// (SOP R11.27). [Motion.of] asserts this in debug builds.
  bool get withinTaskLimit =>
      quick <= _taskLimit && standard <= _taskLimit && emphasis <= _taskLimit;

  /// True when every duration is zero.
  bool get isStill =>
      quick == Duration.zero &&
      standard == Duration.zero &&
      emphasis == Duration.zero &&
      stagger == Duration.zero;

  MotionTokens copyWith({
    Duration? quick,
    Duration? standard,
    Duration? emphasis,
    Duration? stagger,
    Curve? curve,
    Curve? enterCurve,
    Curve? exitCurve,
  }) =>
      MotionTokens(
        quick: quick ?? this.quick,
        standard: standard ?? this.standard,
        emphasis: emphasis ?? this.emphasis,
        stagger: stagger ?? this.stagger,
        curve: curve ?? this.curve,
        enterCurve: enterCurve ?? this.enterCurve,
        exitCurve: exitCurve ?? this.exitCurve,
      );
}

/// Puts an app's [MotionTokens] in the tree, usually once above the app's
/// router, and is the one place every animation asks whether to move.
///
/// ```dart
/// Motion(tokens: const MotionTokens(standard: Duration(milliseconds: 220)), child: app)
/// ```
class Motion extends InheritedWidget {
  const Motion({super.key, required this.tokens, required super.child});

  final MotionTokens tokens;

  /// False when the person asked for less motion: iOS Reduce Motion or
  /// Android Remove animations (`MediaQuery.disableAnimations`).
  static bool enabled(BuildContext context) =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// The app's tokens, or [MotionTokens.still] when motion is off. With no
  /// [Motion] above, the studio defaults are used.
  static MotionTokens of(BuildContext context) {
    if (!enabled(context)) return MotionTokens.still;
    final scope = context.dependOnInheritedWidgetOfExactType<Motion>();
    final tokens = scope?.tokens ?? const MotionTokens();
    assert(
      tokens.withinTaskLimit,
      'quick, standard and emphasis must be 300 ms or less (SOP R11.27)',
    );
    return tokens;
  }

  /// The one gate for packages that do not follow Reduce Motion themselves
  /// (flutter_animate, motor, lottie, rive, confetti; SOP R11.57). Returns
  /// [child] as it is when motion is off, otherwise `animate(child)`.
  ///
  /// ```dart
  /// Motion.gate(context, child: card, animate: (c) => c.animate().fadeIn())
  /// ```
  static Widget gate(
    BuildContext context, {
    required Widget child,
    required Widget Function(Widget child) animate,
  }) =>
      enabled(context) ? animate(child) : child;

  @override
  bool updateShouldNotify(Motion oldWidget) => tokens != oldWidget.tokens;
}
