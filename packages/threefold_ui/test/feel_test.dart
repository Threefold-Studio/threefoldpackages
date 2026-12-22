import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:threefold_ui/threefold_ui.dart';

class _Player implements FeelSoundPlayer {
  final played = <String>[];
  @override
  Future<void> play(String sound) async => played.add(sound);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  List<Object?> haptics() => calls
      .where((c) => c.method == 'HapticFeedback.vibrate')
      .map((c) => c.arguments)
      .toList();

  test('success plays the success notification haptic', () async {
    final feel = Feel(settings: FeelSettings());
    await feel.play(FeelEvent.success);
    expect(haptics(), ['HapticFeedbackType.successNotification']);
  });

  test('selection plays a selection click', () async {
    final feel = Feel(settings: FeelSettings());
    await feel.play(FeelEvent.selection);
    expect(haptics(), ['HapticFeedbackType.selectionClick']);
  });

  test('nothing plays when the Haptics switch is off', () async {
    final feel = Feel(settings: FeelSettings(haptics: false));
    await feel.play(FeelEvent.error);
    expect(haptics(), isEmpty);
  });

  test('nothing plays while haptics are blocked', () async {
    final feel = Feel(settings: FeelSettings(), hapticsBlocked: () => true);
    await feel.play(FeelEvent.success);
    expect(haptics(), isEmpty);
  });

  test('gentle feel plays no haptic for an error', () async {
    final feel = Feel(
      settings: FeelSettings(),
      tokens: const FeelTokens(haptics: FeelTokens.gentle),
    );
    await feel.play(FeelEvent.error);
    expect(haptics(), isEmpty);
  });

  test('sounds play only when the Sounds switch is on', () async {
    final player = _Player();
    final settings = FeelSettings(sounds: false);
    final feel = Feel(
      settings: settings,
      player: player,
      tokens: const FeelTokens(sounds: {FeelEvent.success: 'chime'}),
    );
    await feel.play(FeelEvent.success);
    expect(player.played, isEmpty);

    settings.sounds = true;
    await feel.play(FeelEvent.success);
    expect(player.played, ['chime']);
  });

  test('an event with no sound plays none', () async {
    final player = _Player();
    final feel = Feel(
      settings: FeelSettings(sounds: true),
      player: player,
      tokens: const FeelTokens(sounds: {FeelEvent.success: 'chime'}),
    );
    await feel.play(FeelEvent.selection);
    expect(player.played, isEmpty);
  });

  test('FeelSettings notifies only on a real change', () {
    final settings = FeelSettings();
    var count = 0;
    settings.addListener(() => count++);
    settings.haptics = true;
    settings.sounds = true;
    settings.sounds = true;
    expect(count, 1);
  });
}
