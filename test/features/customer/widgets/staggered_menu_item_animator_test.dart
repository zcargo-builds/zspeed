import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:z_speed/features/customer/widgets/staggered_menu_item_animator.dart';

void main() {
  group('StaggeredMenuItemAnimator', () {
    testWidgets('renders child correctly and animates into full opacity',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StaggeredMenuItemAnimator(
              index: 0,
              staggerDelay: Duration(milliseconds: 50),
              animationDuration: Duration(milliseconds: 400),
              child: Text('Delicious Pizza'),
            ),
          ),
        ),
      );

      // Child is in tree immediately
      expect(find.text('Delicious Pizza'), findsOneWidget);

      // Fast-forward past animation duration
      await tester.pumpAndSettle();

      // Opacity is fully 1.0
      final opacityFinder = find.byType(Opacity);
      expect(opacityFinder, findsOneWidget);
      final opacityWidget = tester.widget<Opacity>(opacityFinder);
      expect(opacityWidget.opacity, 1.0);
    });

    testWidgets('staggers execution based on index', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StaggeredMenuItemAnimator(
                  index: 0,
                  staggerDelay: Duration(milliseconds: 100),
                  animationDuration: Duration(milliseconds: 300),
                  child: Text('Item 0'),
                ),
                StaggeredMenuItemAnimator(
                  index: 1,
                  staggerDelay: Duration(milliseconds: 100),
                  animationDuration: Duration(milliseconds: 300),
                  child: Text('Item 1'),
                ),
              ],
            ),
          ),
        ),
      );

      // At 50ms: Item 0 is animating, Item 1 timer hasn't fired yet
      await tester.pump(const Duration(milliseconds: 50));

      final opacities = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .toList();

      expect(opacities.length, 2);
      expect(opacities[0], greaterThan(0.0));
      expect(opacities[1], 0.0);

      // Advance 100ms so Timer fires, plus 50ms for animation frames
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));

      final opacitiesAfter = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .toList();

      expect(opacitiesAfter[1], greaterThan(0.0));

      // Finish all animations
      await tester.pumpAndSettle();

      final opacitiesFinished = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .toList();

      expect(opacitiesFinished[0], 1.0);
      expect(opacitiesFinished[1], 1.0);
    });

    testWidgets('immediately completes when animations are disabled',
        (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: StaggeredMenuItemAnimator(
                index: 5,
                child: Text('Accessible Item'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      final opacityWidget = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacityWidget.opacity, 1.0);
    });
  });
}
