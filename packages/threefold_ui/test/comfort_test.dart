import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:threefold_ui/src/comfort_signals.g.dart';
import 'package:threefold_ui/threefold_ui.dart';

const _readChannel =
    'dev.flutter.pigeon.threefold_ui.ComfortSignalsHostApi.read';
const _changedChannel =
    'dev.flutter.pigeon.threefold_ui.ComfortSignalsFlutterApi.changed';
const MessageCodec<Object?> _codec = ComfortSignalsHostApi.pigeonChannelCodec;

ComfortReading _reading({
  bool reduceTransparency = false,
  bool lowPowerMode = false,
  ThermalLevel thermal = ThermalLevel.nominal,
}) => ComfortReading(
  reduceTransparency: reduceTransparency,
  lowPowerMode: lowPowerMode,
  thermal: thermal,
);

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Answers the host API's read with [reading] (or with whatever [answer]
/// completes with) and counts the calls.
int _reads = 0;
void _mockRead(FutureOr<ComfortReading> Function() answer) {
  _messenger.setMockMessageHandler(_readChannel, (ByteData? message) async {
    _reads++;
    return _codec.encodeMessage(<Object?>[await answer()]);
  });
}

/// Sends a change from the phone to Dart, as the Swift or Kotlin side does.
Future<void> _sendChange(ComfortReading reading) =>
    _messenger.handlePlatformMessage(
      _changedChannel,
      _codec.encodeMessage(<Object?>[reading]),
      (_) {},
    );

Widget _host({
  bool reduceMotion = false,
  bool highContrast = false,
  required Widget child,
}) => MediaQuery(
  data: MediaQueryData(
    disableAnimations: reduceMotion,
    highContrast: highContrast,
  ),
  child: Directionality(textDirection: TextDirection.ltr, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _reads = 0);
  tearDown(() {
    _messenger.setMockMessageHandler(_readChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('ComfortSignals', () {
    test('everything off by default', () {
      const s = ComfortSignals.none;
      expect(s.preferSimpleEffects, isFalse);
      expect(s.preferSolidSurfaces, isFalse);
      expect(s.hot, isFalse);
    });

    test('any signal asks for simple effects', () {
      for (final s in const [
        ComfortSignals(reduceTransparency: true),
        ComfortSignals(lowPowerMode: true),
        ComfortSignals(thermal: ThermalLevel.serious),
        ComfortSignals(thermal: ThermalLevel.critical),
        ComfortSignals(reduceMotion: true),
      ]) {
        expect(s.preferSimpleEffects, isTrue, reason: '$s');
        expect(s.preferSolidSurfaces, isTrue, reason: '$s');
      }
    });

    test('only serious and critical count as hot', () {
      expect(const ComfortSignals(thermal: ThermalLevel.fair).hot, isFalse);
      expect(
        const ComfortSignals(thermal: ThermalLevel.fair).preferSimpleEffects,
        isFalse,
      );
      expect(const ComfortSignals(thermal: ThermalLevel.serious).hot, isTrue);
    });

    test('Increase Contrast asks for solid surfaces, not simple effects', () {
      const s = ComfortSignals(highContrast: true);
      expect(s.preferSimpleEffects, isFalse);
      expect(s.preferSolidSurfaces, isTrue);
    });

    test('value equality and copyWith', () {
      const a = ComfortSignals(lowPowerMode: true);
      expect(a, const ComfortSignals(lowPowerMode: true));
      expect(a.hashCode, const ComfortSignals(lowPowerMode: true).hashCode);
      expect(a.copyWith(lowPowerMode: false), ComfortSignals.none);
      expect(a.toString(), contains('lowPowerMode: true'));
    });
  });

  group('DeviceComfort', () {
    test('start reads the phone through the host API', () async {
      _mockRead(
        () => _reading(
          reduceTransparency: true,
          lowPowerMode: true,
          thermal: ThermalLevel.serious,
        ),
      );
      final comfort = DeviceComfort();
      var notified = 0;
      comfort.addListener(() => notified++);
      await comfort.start();
      expect(_reads, 1);
      expect(
        comfort.value,
        const ComfortSignals(
          reduceTransparency: true,
          lowPowerMode: true,
          thermal: ThermalLevel.serious,
        ),
      );
      expect(notified, 1);
      await comfort.start(); // a second start does nothing
      expect(_reads, 1);
      comfort.dispose();
    });

    test('a change from the phone updates the value', () async {
      _mockRead(_reading);
      final comfort = DeviceComfort();
      await comfort.start();
      expect(comfort.value, ComfortSignals.none);
      await _sendChange(_reading(lowPowerMode: true));
      expect(comfort.value.lowPowerMode, isTrue);
      expect(comfort.value.preferSimpleEffects, isTrue);
      await _sendChange(_reading(thermal: ThermalLevel.critical));
      expect(comfort.value.lowPowerMode, isFalse);
      expect(comfort.value.hot, isTrue);
      comfort.dispose();
    });

    test('a change that arrives during a read wins over the read', () async {
      final answer = Completer<ComfortReading>();
      _mockRead(() => answer.future);
      final comfort = DeviceComfort();
      final started = comfort.start();
      await Future<void>.delayed(Duration.zero);
      await _sendChange(_reading(reduceTransparency: true));
      answer.complete(_reading());
      await started;
      expect(comfort.value.reduceTransparency, isTrue);
      comfort.dispose();
    });

    test(
      'no platform side (tests, a missing plugin): every signal off',
      () async {
        final comfort = DeviceComfort();
        await comfort.start();
        expect(comfort.value, ComfortSignals.none);
        comfort.dispose();
      },
    );

    test('a platform error keeps every signal off', () async {
      _messenger.setMockMessageHandler(_readChannel, (_) async {
        return _codec.encodeMessage(<Object?>['boom', 'failed', null]);
      });
      final comfort = DeviceComfort();
      await comfort.start();
      expect(comfort.value, ComfortSignals.none);
      comfort.dispose();
    });

    test('unsupported platforms never call the platform', () async {
      _mockRead(() => _reading(lowPowerMode: true));
      for (final p in [
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.fuchsia,
      ]) {
        debugDefaultTargetPlatformOverride = p;
        expect(DeviceComfort.platformSupported, isFalse);
        final comfort = DeviceComfort();
        await comfort.start();
        expect(comfort.value, ComfortSignals.none);
        comfort.dispose();
      }
      expect(_reads, 0);
    });

    test('iOS is supported too', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(DeviceComfort.platformSupported, isTrue);
      _mockRead(() => _reading(reduceTransparency: true));
      final comfort = DeviceComfort();
      await comfort.start();
      expect(comfort.value.reduceTransparency, isTrue);
      comfort.dispose();
    });

    test('dispose stops listening for changes', () async {
      _mockRead(_reading);
      final comfort = DeviceComfort();
      await comfort.start();
      comfort.dispose();
      ByteData? reply = ByteData(1);
      await _messenger.handlePlatformMessage(
        _changedChannel,
        _codec.encodeMessage(<Object?>[_reading(lowPowerMode: true)]),
        (data) => reply = data,
      );
      expect(reply, isNull); // no handler left
      expect(comfort.value, ComfortSignals.none);
    });

    testWidgets('reads again when the app comes back', (tester) async {
      var low = false;
      _mockRead(() => _reading(lowPowerMode: low));
      final comfort = DeviceComfort();
      await comfort.start();
      expect(_reads, 1);
      low = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(_reads, 2);
      expect(comfort.value.lowPowerMode, isTrue);
      comfort.dispose();
    });

    test('fixed never touches the platform and can be changed', () async {
      _mockRead(() => _reading(lowPowerMode: true));
      final comfort = DeviceComfort.fixed(
        const ComfortSignals(reduceTransparency: true, reduceMotion: true),
      );
      // Reduce Motion and Increase Contrast come from MediaQuery, not here.
      expect(comfort.value, const ComfortSignals(reduceTransparency: true));
      await comfort.start();
      expect(_reads, 0);
      var notified = 0;
      comfort.addListener(() => notified++);
      comfort.debugSetValue(const ComfortSignals(lowPowerMode: true));
      expect(comfort.value.lowPowerMode, isTrue);
      expect(notified, 1);
      comfort.debugSetValue(const ComfortSignals(lowPowerMode: true));
      expect(notified, 1); // same value, no rebuild
      comfort.dispose();
    });
  });

  group('Comfort.of', () {
    testWidgets('all off with no Comfort above', (tester) async {
      late ComfortSignals seen;
      await tester.pumpWidget(
        _host(
          child: Builder(
            builder: (context) {
              seen = Comfort.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, ComfortSignals.none);
      expect(seen.preferSimpleEffects, isFalse);
    });

    testWidgets('Reduce Motion and Increase Contrast come from MediaQuery', (
      tester,
    ) async {
      late ComfortSignals seen;
      await tester.pumpWidget(
        _host(
          reduceMotion: true,
          highContrast: true,
          child: Builder(
            builder: (context) {
              seen = Comfort.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen.reduceMotion, isTrue);
      expect(seen.highContrast, isTrue);
      expect(seen.preferSimpleEffects, isTrue);
      expect(seen.preferSolidSurfaces, isTrue);
    });

    testWidgets('rebuilds when a phone signal changes', (tester) async {
      _mockRead(_reading);
      final comfort = DeviceComfort();
      await tester.runAsync(comfort.start);
      var builds = 0;
      late ComfortSignals seen;
      await tester.pumpWidget(
        _host(
          child: Comfort(
            comfort: comfort,
            child: Builder(
              builder: (context) {
                builds++;
                seen = Comfort.of(context);
                return Text(seen.preferSimpleEffects ? 'solid' : 'glass');
              },
            ),
          ),
        ),
      );
      expect(find.text('glass'), findsOneWidget);
      await _sendChange(_reading(lowPowerMode: true));
      await tester.pump();
      expect(find.text('solid'), findsOneWidget);
      expect(seen.lowPowerMode, isTrue);
      expect(builds, 2);
      await tester.pumpWidget(const SizedBox());
      comfort.dispose();
    });

    testWidgets('a fixed DeviceComfort drives previews and tests', (
      tester,
    ) async {
      final comfort = DeviceComfort.fixed();
      await tester.pumpWidget(
        _host(
          child: Comfort(
            comfort: comfort,
            child: Builder(
              builder: (context) => Text(
                Comfort.of(context).preferSimpleEffects ? 'solid' : 'glass',
              ),
            ),
          ),
        ),
      );
      expect(find.text('glass'), findsOneWidget);
      comfort.debugSetValue(
        const ComfortSignals(thermal: ThermalLevel.serious),
      );
      await tester.pump();
      expect(find.text('solid'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      comfort.dispose();
    });
  });
}
