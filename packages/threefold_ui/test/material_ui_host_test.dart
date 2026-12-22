// Every public widget hosted the way studio apps build (SOP R1.5): a
// material_ui MaterialApp and Scaffold, with no flutter/material ancestor.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:threefold_ui/threefold_ui.dart';

Future<void> _host(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    builder: devBannerBuilder(enabled: true),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  final cases = <String, Widget Function()>{
    'DevBanner': () => const DevBanner(enabled: true, child: Text('child')),
    'DevTile': () => DevTile(
      label: 'Add 500 coins',
      subtitle: 'This phone only',
      onTap: () {},
      trailing: Switch(value: true, onChanged: (_) {}),
    ),
    'DevSectionHeader': () => const DevSectionHeader(),
    'DevBadge': () => const DevBadge(),
    'GloveButton filled': () =>
        GloveButton(label: 'Go', semanticLabel: 'Go', onPressed: () {}),
    'GloveButton outlined': () => GloveButton(
      label: 'Go',
      semanticLabel: 'Go',
      icon: Icons.check,
      variant: GloveButtonVariant.outlined,
      onPressed: () {},
    ),
    'GloveButton text': () => GloveButton(
      label: 'Go',
      semanticLabel: 'Go',
      variant: GloveButtonVariant.text,
      onPressed: () {},
    ),
    'LabeledIconButton': () => LabeledIconButton(
      icon: Icons.add,
      semanticLabel: 'Add',
      onPressed: () {},
    ),
    'GloveIconButton': () => GloveIconButton(
      icon: Icons.add,
      semanticLabel: 'Add',
      onPressed: () {},
    ),
    'PermissionExplainer': () => PermissionExplainer(
      headline: 'Turn on notifications',
      reason: 'So you hear about urgent posts.',
      allowLabel: 'Turn On Notifications',
      onAllow: () {},
      onOpenSettings: () {},
      notNowLabel: 'Not Now',
      onNotNow: () {},
    ),
    'PermissionExplainer denied forever': () => PermissionExplainer(
      headline: 'Turn on notifications',
      reason: 'So you hear about urgent posts.',
      allowLabel: 'Turn On Notifications',
      onAllow: () {},
      onOpenSettings: () {},
      deniedForever: true,
      deniedMessage: 'Notifications are off in Settings.',
    ),
    'EmptyState': () => EmptyState(
      icon: Icons.inbox_outlined,
      title: 'Nothing yet',
      message: 'Nothing was posted.',
      action: GloveButton(
        label: 'Refresh',
        semanticLabel: 'Refresh',
        onPressed: () {},
      ),
    ),
    'LoadingState': () =>
        const LoadingState(semanticLabel: 'Loading', message: 'Loading'),
    'ErrorState': () => ErrorState(
      title: 'Could not load',
      message: 'Check the connection.',
      onRetry: () {},
      retryLabel: 'Try Again',
    ),
    'StaleBanner': () => StaleBanner(
      message: 'Showing saved data',
      onRetry: () {},
      retryLabel: 'Retry',
    ),
  };

  for (final MapEntry(key: name, value: build) in cases.entries) {
    testWidgets('$name builds inside a material_ui Scaffold', (tester) async {
      await _host(tester, build());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('PermissionExplainerScreen builds inside a material_ui app', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PermissionExplainerScreen(
          appBar: AppBar(title: const Text('Notifications')),
          explainer: PermissionExplainer(
            headline: 'Turn on notifications',
            reason: 'So you hear about urgent posts.',
            allowLabel: 'Turn On Notifications',
            onAllow: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('taps reach the callbacks inside a material_ui Scaffold', (
    tester,
  ) async {
    var taps = 0;
    await _host(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DevTile(label: 'Reset', onTap: () => taps++),
          GloveButton(
            label: 'Go',
            semanticLabel: 'Go',
            onPressed: () => taps++,
          ),
          GloveIconButton(
            icon: Icons.add,
            semanticLabel: 'Add',
            onPressed: () => taps++,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Reset (Dev)'));
    await tester.tap(find.text('Go'));
    await tester.tap(find.byType(GloveIconButton));
    expect(taps, 3);
  });

  testWidgets('the app\'s material_ui theme reaches the widgets', (
    tester,
  ) async {
    const brand = Color(0xFF123456);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: brand)
              .copyWith(primary: brand),
        ),
        home: Scaffold(
          body: Center(
            child: GloveButton(
              label: 'Go',
              semanticLabel: 'Go',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );
    final filled = find.descendant(
      of: find.byType(FilledButton),
      matching: find.byType(Material),
    );
    expect(tester.widget<Material>(filled.first).color, brand);
  });
}
