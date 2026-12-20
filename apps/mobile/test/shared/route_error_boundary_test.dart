// @summary Tests PRF-08 error containment on routes: the home route, pushed screens, retry recovery, and an audit that no screen route bypasses the boundary.
// SG:PRF-08
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/app/sg_shell.dart';
import 'package:sargoshi/core/errors/sg_error.dart';
import 'package:sargoshi/shared/sg_error_boundary.dart';

import '../support/sg_test_support.dart';

void main() {
  testWidgets(
    'home route is wrapped in SgRouteErrorBoundary and SgErrorBoundary',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(appLanguage: 'en', child: const SargoshiApp()),
      );
      expect(find.byType(SgRouteErrorBoundary), findsOneWidget);
      expect(find.byType(SgErrorBoundary), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SgErrorBoundary),
          matching: find.byType(SgShell),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'pushed SgErrorRoute wraps its screen, keeps the rest alive, and retries with localised labels',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(appLanguage: 'en', child: const SargoshiApp()),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      final shouldThrow = ValueNotifier<bool>(true);
      addTearDown(shouldThrow.dispose);
      final reports = <SgAppError>[];
      navigator.push(
        SgErrorRoute<void>(
          logEvent: 'pushed-route',
          onReport: reports.add,
          builder: (context) => Scaffold(
            body: Row(
              children: [
                const Text('Rest of pushed screen'),
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: shouldThrow,
                    builder: (context, value, _) {
                      if (value) throw StateError('pushed screen failed');
                      return const Text('Pushed screen recovered');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(SgRouteErrorBoundary), findsNWidgets(2));
      expect(find.text('Rest of pushed screen'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-card')), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Report'), findsOneWidget);
      expect(tester.takeException(), isStateError);

      await tester.tap(find.byKey(const ValueKey('sg-error-report')));
      await tester.pump();
      expect(reports, hasLength(1));
      expect(reports.single.kind, SgErrorKind.ui);

      shouldThrow.value = false;
      await tester.tap(find.byKey(const ValueKey('sg-error-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Pushed screen recovered'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-card')), findsNothing);
      expect(find.text('Rest of pushed screen'), findsOneWidget);
      expect(navigator.canPop(), isTrue);
    },
  );

  testWidgets(
    'a failing route builder is contained instead of showing a red screen',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(appLanguage: 'en', child: const SargoshiApp()),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        SgErrorRoute<void>(
          logEvent: 'broken-route',
          builder: (context) => throw StateError('whole route failed'),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('sg-error-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-retry')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-report')), findsOneWidget);
      expect(tester.takeException(), isStateError);
    },
  );

  test('audit: no production page route bypasses SgErrorRoute or SgRouteErrorBoundary', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue);
    final offenders = <String>[];
    final routePatterns = [
      RegExp(r'\bMaterialPageRoute\s*<'),
      RegExp(r'\bPageRouteBuilder\s*<'),
      RegExp(r'\bCupertinoPageRoute\s*<'),
    ];
    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path.contains('lib/debug/')) continue;
      if (path.endsWith('lib/shared/sg_error_boundary.dart')) continue;
      final text = entity.readAsStringSync();
      for (final pattern in routePatterns) {
        if (pattern.hasMatch(text)) offenders.add(path);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Every screen route must use SgErrorRoute or SgRouteErrorBoundary: $offenders',
    );
  });
}
