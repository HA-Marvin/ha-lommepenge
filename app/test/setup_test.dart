// The child's tablet's setup page (Del I5): it shows which special
// permissions Android has granted and opens the system page for a missing one.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lommepenge_app/l10n/l10n.dart';
import 'package:lommepenge_app/screens/setup_screen.dart';
import 'package:lommepenge_app/services/native_bridge.dart';

class FakeBridge extends NativeBridge {
  PermissionStatus status;
  final opened = <PermissionKind>[];

  FakeBridge(this.status);

  @override
  Future<PermissionStatus> permissions() async => status;

  @override
  Future<void> openPermission(PermissionKind kind) async => opened.add(kind);
}

Future<void> _pump(WidgetTester tester, NativeBridge bridge) async {
  // A tablet-sized window, so every tile is built.
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: SetupScreen(native: bridge),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('permission status is read from the Android map', () {
    final status = PermissionStatus.fromMap({
      'usageAccess': true,
      'overlay': true,
      'notifications': true,
      'batteryUnrestricted': false,
      'sdk': 34,
      'manufacturer': 'samsung',
    });
    expect(status.usageAccess, isTrue);
    expect(status.batteryUnrestricted, isFalse);
    expect(status.sdk, 34);
    expect(status.childTabletReady, isFalse);
    // No answer (tests, other platforms): everything is missing.
    expect(PermissionStatus.fromMap(null).childTabletReady, isFalse);
  });

  testWidgets('missing permissions have a button to their system page',
      (tester) async {
    final bridge = FakeBridge(const PermissionStatus(
      usageAccess: true,
      overlay: false,
      notifications: true,
      batteryUnrestricted: true,
      sdk: 34,
    ));
    await _pump(tester, bridge);

    expect(find.text('Usage access'), findsOneWidget);
    expect(find.text('Restricted settings'), findsOneWidget);
    // Only the overlay is missing, so there is exactly one "Open" button.
    expect(find.widgetWithText(FilledButton, 'Open'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Open'));
    expect(bridge.opened, [PermissionKind.overlay]);

    await tester.tap(find.widgetWithText(OutlinedButton, 'App info').first);
    expect(bridge.opened.last, PermissionKind.appInfo);
  });

  testWidgets('the status is read again when the app comes back',
      (tester) async {
    final bridge = FakeBridge(const PermissionStatus(sdk: 34));
    await _pump(tester, bridge);
    expect(find.widgetWithText(FilledButton, 'Open'), findsNWidgets(4));

    bridge.status = const PermissionStatus(
      usageAccess: true,
      overlay: true,
      notifications: true,
      batteryUnrestricted: true,
      sdk: 34,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Open'), findsNothing);
  });

  testWidgets('restricted settings are only explained from Android 13',
      (tester) async {
    await _pump(tester, FakeBridge(const PermissionStatus(sdk: 30)));
    expect(find.text('Restricted settings'), findsNothing);
  });
}
