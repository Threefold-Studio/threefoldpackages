// SOP R11.65: the iPhone Duo window placement and the navigation that
// follows it.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:threefold_ui/src/duo_window.g.dart';
import 'package:threefold_ui/threefold_ui.dart';

const _readChannel = 'dev.flutter.pigeon.threefold_ui.DuoWindowHostApi.read';
const _changedChannel =
    'dev.flutter.pigeon.threefold_ui.DuoWindowFlutterApi.changed';
const MessageCodec<Object?> _codec = DuoWindowHostApi.pigeonChannelCodec;

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

void _mockRead(DuoReading reading) {
  _messenger.setMockMessageHandler(
    _readChannel,
    (ByteData? message) async => _codec.encodeMessage(<Object?>[reading]),
  );
}

Future<void> _sendChange(DuoReading reading) =>
    _messenger.handlePlatformMessage(
      _changedChannel,
      _codec.encodeMessage(<Object?>[reading]),
      (_) {},
    );

const _destinations = [
  DuoNavDestination(icon: Icon(Icons.home), label: 'Home'),
  DuoNavDestination(icon: Icon(Icons.settings), label: 'Settings'),
];

Widget _app(DuoWindow window) => DuoScope(
  window: window,
  child: MaterialApp(
    home: DuoNavScaffold(
      destinations: _destinations,
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      body: const TextField(key: Key('typed')),
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    _messenger.setMockMessageHandler(_readChannel, null);
  });

  group('DuoPlacement', () {
    test('none is not a Duo and keeps the rail on the left', () {
      expect(DuoPlacement.none.isDuo, isFalse);
      expect(DuoPlacement.none.railOnRight, isFalse);
    });

    test('the rail goes right only on a Duo, on the right side', () {
      expect(
        const DuoPlacement(isDuo: true, side: NavSide.right).railOnRight,
        isTrue,
      );
      expect(
        const DuoPlacement(isDuo: true, side: NavSide.left).railOnRight,
        isFalse,
      );
      expect(
        const DuoPlacement(isDuo: true, side: NavSide.full).railOnRight,
        isFalse,
      );
      expect(const DuoPlacement(side: NavSide.right).railOnRight, isFalse);
    });

    test('equality and hashCode follow the fields', () {
      const a = DuoPlacement(isDuo: true, side: NavSide.left);
      const b = DuoPlacement(isDuo: true, side: NavSide.left);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == const DuoPlacement(isDuo: true), isFalse);
      expect(a.toString(), contains('left'));
    });
  });

  group('DuoWindow', () {
    test('does nothing off iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final window = DuoWindow();
      await window.start();
      expect(window.value, DuoPlacement.none);
      window.dispose();
    });

    test('reads the phone on start and follows its changes', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      _mockRead(DuoReading(duoDisplay: true, side: NavSide.full));
      final window = DuoWindow();
      await window.start();
      expect(window.value, const DuoPlacement(isDuo: true));
      await _sendChange(DuoReading(duoDisplay: true, side: NavSide.right));
      expect(
        window.value,
        const DuoPlacement(isDuo: true, side: NavSide.right),
      );
      window.dispose();
    });

    test('stays none when the platform side is missing', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final window = DuoWindow();
      await window.start();
      expect(window.value, DuoPlacement.none);
      window.dispose();
    });

    test('fixed never touches the platform and notifies on change', () {
      final window = DuoWindow.fixed();
      var calls = 0;
      window.addListener(() => calls++);
      window.debugSetValue(const DuoPlacement(isDuo: true));
      window.debugSetValue(const DuoPlacement(isDuo: true));
      expect(calls, 1);
      window.dispose();
    });
  });

  group('DuoNavScaffold', () {
    testWidgets('other phones keep the bottom bar', (tester) async {
      await tester.pumpWidget(_app(DuoWindow.fixed()));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    for (final side in NavSide.values) {
      testWidgets('on a Duo the rail is a side rail (${side.name})', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(DuoWindow.fixed(DuoPlacement(isDuo: true, side: side))),
        );
        expect(find.byType(NavigationBar), findsNothing);
        final rail = tester.getCenter(find.byType(NavigationRail)).dx;
        final body = tester.getCenter(find.byKey(const Key('typed'))).dx;
        if (side == NavSide.right) {
          expect(rail, greaterThan(body));
        } else {
          expect(rail, lessThan(body));
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final side in [NavSide.left, NavSide.right]) {
      testWidgets(
        'right-to-left text keeps the rail on its screen edge (${side.name})',
        (tester) async {
          await tester.pumpWidget(
            DuoScope(
              window: DuoWindow.fixed(DuoPlacement(isDuo: true, side: side)),
              child: MaterialApp(
                builder: (context, child) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
                home: DuoNavScaffold(
                  destinations: _destinations,
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                  body: const TextField(key: Key('typed')),
                ),
              ),
            ),
          );
          final rail = tester.getCenter(find.byType(NavigationRail)).dx;
          final body = tester.getCenter(find.byKey(const Key('typed'))).dx;
          if (side == NavSide.right) {
            expect(rail, greaterThan(body));
          } else {
            expect(rail, lessThan(body));
          }
        },
      );
    }

    testWidgets('upright on the inner display the page keeps 600 points', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(669, 951) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        DuoScope(
          window: DuoWindow.fixed(const DuoPlacement(isDuo: true)),
          child: MaterialApp(
            home: DuoNavScaffold(
              destinations: _destinations,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              body: const SizedBox.expand(key: Key('page')),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(NavigationRail)).width,
        lessThanOrEqualTo(68),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const Key('page'))).width,
        greaterThanOrEqualTo(600),
      );
    });

    testWidgets('the body keeps its typed text when the rail moves', (
      tester,
    ) async {
      final window = DuoWindow.fixed();
      await tester.pumpWidget(_app(window));
      await tester.enterText(find.byKey(const Key('typed')), 'kept');
      window.debugSetValue(const DuoPlacement(isDuo: true));
      await tester.pump();
      window.debugSetValue(
        const DuoPlacement(isDuo: true, side: NavSide.right),
      );
      await tester.pump();
      expect(find.text('kept'), findsOneWidget);
      window.dispose();
    });

    testWidgets('DuoScope.of is none with no scope above', (tester) async {
      late DuoPlacement seen;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            seen = DuoScope.of(context);
            return const SizedBox();
          },
        ),
      );
      expect(seen, DuoPlacement.none);
    });
  });
}
