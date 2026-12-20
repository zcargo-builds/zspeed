import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:z_speed/core/widgets/app_staggered_animator.dart';

void main() {
  group('AppStaggeredItemAnimator', () {
    testWidgets('renders child and finishes at full opacity', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppStaggeredItemAnimator(
              index: 0,
              staggerDelay: Duration(milliseconds: 50),
              animationDuration: Duration(milliseconds: 300),
              child: Text('Animated Card'),
            ),
          ),
        ),
      );

      expect(find.text('Animated Card'), findsOneWidget);

      await tester.pumpAndSettle();

      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 1.0);
    });

    testWidgets('staggers multiple items based on index', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppStaggeredItemAnimator(
                  index: 0,
                  staggerDelay: Duration(milliseconds: 100),
                  animationDuration: Duration(milliseconds: 300),
                  child: Text('First'),
                ),
                AppStaggeredItemAnimator(
                  index: 1,
                  staggerDelay: Duration(milliseconds: 100),
                  animationDuration: Duration(milliseconds: 300),
                  child: Text('Second'),
                ),
              ],
            ),
          ),
        ),
      );

      // At 50ms: Item 0 is animating, Item 1 is delayed until 100ms
      await tester.pump(const Duration(milliseconds: 50));

      final opacities = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .toList();

      expect(opacities[0], greaterThan(0.0));
      expect(opacities[1], 0.0);

      // Advance past delay
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));

      final opacitiesAfter = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .toList();

      expect(opacitiesAfter[1], greaterThan(0.0));

      await tester.pumpAndSettle();
    });

    testWidgets('supports horizontal slideEntranceDirection', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppStaggeredItemAnimator(
              index: 0,
              direction: SlideEntranceDirection.startToEnd,
              child: Text('Drawer Link'),
            ),
          ),
        ),
      );

      expect(find.text('Drawer Link'), findsOneWidget);
      await tester.pumpAndSettle();

      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 1.0);
    });

    testWidgets('completes instantly when disableAnimations is true',
        (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: AppStaggeredItemAnimator(
                index: 4,
                child: Text('Fast Accessible Item'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 1.0);
    });
  });
}
