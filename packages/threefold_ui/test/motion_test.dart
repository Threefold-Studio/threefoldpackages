import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:threefold_ui/threefold_ui.dart';

Widget _host({required bool reduceMotion, required Widget child}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduceMotion),
  child: Directionality(textDirection: TextDirection.ltr, child: child),
);

void main() {
  const custom = MotionTokens(standard: Duration(milliseconds: 220));

  testWidgets('Motion.of returns the app tokens when motion is on', (
    tester,
  ) async {
    late MotionTokens seen;
    await tester.pumpWidget(
      _host(
        reduceMotion: false,
        child: Motion(
          tokens: custom,
          child: Builder(
            builder: (context) {
              seen = Motion.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen.standard, const Duration(milliseconds: 220));
    expect(seen.isStill, isFalse);
  });

  testWidgets('Motion.of returns still tokens under Reduce Motion', (
    tester,
  ) async {
    late MotionTokens seen;
    late bool enabled;
    await tester.pumpWidget(
      _host(
        reduceMotion: true,
        child: Motion(
          tokens: custom,
          child: Builder(
            builder: (context) {
              seen = Motion.of(context);
              enabled = Motion.enabled(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(enabled, isFalse);
    expect(seen.isStill, isTrue);
    expect(seen.emphasis, Duration.zero);
  });

  testWidgets('Motion.of falls back to studio defaults with no Motion above', (
    tester,
  ) async {
    late MotionTokens seen;
    await tester.pumpWidget(
      _host(
        reduceMotion: false,
        child: Builder(
          builder: (context) {
            seen = Motion.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.emphasis, const Duration(milliseconds: 300));
  });

  testWidgets('Motion.gate animates only when motion is on', (tester) async {
    const plain = SizedBox(key: Key('plain'));
    Widget animate(Widget c) =>
        KeyedSubtree(key: const Key('animated'), child: c);

    await tester.pumpWidget(
      _host(
        reduceMotion: false,
        child: Builder(
          builder: (context) =>
              Motion.gate(context, child: plain, animate: animate),
        ),
      ),
    );
    expect(find.byKey(const Key('animated')), findsOneWidget);

    await tester.pumpWidget(
      _host(
        reduceMotion: true,
        child: Builder(
          builder: (context) =>
              Motion.gate(context, child: plain, animate: animate),
        ),
      ),
    );
    expect(find.byKey(const Key('animated')), findsNothing);
    expect(find.byKey(const Key('plain')), findsOneWidget);
  });

  test('withinTaskLimit flags durations over 300 ms', () {
    expect(const MotionTokens().withinTaskLimit, isTrue);
    expect(
      const MotionTokens(emphasis: Duration(milliseconds: 400)).withinTaskLimit,
      isFalse,
    );
  });

  testWidgets('Motion.of asserts on a task duration over 300 ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        reduceMotion: false,
        child: Motion(
          tokens: const MotionTokens(emphasis: Duration(milliseconds: 400)),
          child: Builder(
            builder: (context) {
              Motion.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);
  });

  test('copyWith keeps the fields it is not given', () {
    final t = custom.copyWith(quick: const Duration(milliseconds: 100));
    expect(t.quick, const Duration(milliseconds: 100));
    expect(t.standard, const Duration(milliseconds: 220));
  });
}
