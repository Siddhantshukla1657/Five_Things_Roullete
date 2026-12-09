import 'package:five_things_roulette/widgets/count_dots.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('CountDots fills on tap, undoes on long-press, and caps at total',
      (WidgetTester tester) async {
    var latestFilled = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: CountDots(
              totalCount: 3,
              onFilledChanged: (count) => latestFilled = count,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(CountDots));
    await tester.pumpAndSettle();
    expect(latestFilled, 1);

    await tester.tap(find.byType(CountDots));
    await tester.pumpAndSettle();
    expect(latestFilled, 2);

    await tester.longPress(find.byType(CountDots));
    await tester.pumpAndSettle();
    expect(latestFilled, 1);

    await tester.tap(find.byType(CountDots));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CountDots));
    await tester.pumpAndSettle();
    expect(latestFilled, 3);

    // Extra tap beyond totalCount stays at 3.
    await tester.tap(find.byType(CountDots));
    await tester.pumpAndSettle();
    expect(latestFilled, 3);
  });
}
