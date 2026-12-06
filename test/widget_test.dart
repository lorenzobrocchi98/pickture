import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickture/widgets/progress_bar.dart';
import 'package:pickture/widgets/swipe_buttons.dart';

void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: Center(child: child)));

  testWidgets('swipe buttons show text labels and call back', (tester) async {
    var kept = 0;
    var deleted = 0;
    await tester.pumpWidget(wrap(SwipeButtons(
      deleteLabel: 'DELETE',
      undoLabel: 'UNDO',
      keepLabel: 'KEEP',
      onDelete: () => deleted++,
      onKeep: () => kept++,
      onUndo: null,
    )));

    expect(find.text('DELETE'), findsOneWidget);
    expect(find.text('KEEP'), findsOneWidget);
    expect(find.text('UNDO'), findsOneWidget);

    await tester.tap(find.text('KEEP'));
    await tester.tap(find.text('DELETE'));
    await tester.tap(find.text('UNDO')); // Disabled: no effect.
    expect(kept, 1);
    expect(deleted, 1);
  });

  testWidgets('progress bar shows its label', (tester) async {
    await tester.pumpWidget(wrap(const ReviewProgressBar(
      done: 120,
      total: 200,
      label: '120 of 200 reviewed',
    )));
    expect(find.text('120 of 200 reviewed'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.6, 1e-9));
  });
}
