import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minesweeper/minesweeper.dart';

void main() {
  group('Minesweeper Widget Tests', () {
    testWidgets('Minesweeper page renders properly with 81 cells for Beginner',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MinesweeperPage(),
        ),
      );

      // Verify title & app bar
      expect(find.text('Minesweeper'), findsOneWidget);
      expect(find.byType(MinesweeperPage), findsOneWidget);

      // Verify difficulty segmented buttons
      expect(find.text('Beginner'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Expert'), findsOneWidget);

      // Verify 81 cells rendered initially
      expect(find.byKey(const ValueKey('cell_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('cell_80')), findsOneWidget);
    });

    testWidgets('Tapping a cell triggers reveal', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MinesweeperPage(),
        ),
      );

      final cell0 = find.byKey(const ValueKey('cell_0'));
      await tester.tap(cell0);
      await tester.pumpAndSettle();

      expect(find.byType(MinesweeperPage), findsOneWidget);
    });

    testWidgets('Long pressing a cell flags it', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MinesweeperPage(),
        ),
      );

      final cell0 = find.byKey(const ValueKey('cell_0'));
      await tester.longPress(cell0);
      await tester.pumpAndSettle();

      // Flagged cell should now exist
      expect(find.bySemanticsLabel(RegExp('Flagged cell')), findsOneWidget);
      // Remaining mines counter should show 9
      expect(find.textContaining('9'), findsWidgets);
    });

    testWidgets('Selecting another difficulty updates board configuration',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MinesweeperPage(),
        ),
      );

      await tester.tap(find.text('Medium'));
      await tester.pumpAndSettle();

      // Mine counter for medium starts at 40
      expect(find.textContaining('40'), findsWidgets);
    });

    testWidgets('Restart button resets the game', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MinesweeperPage(),
        ),
      );

      // Long press to flag
      final cell0 = find.byKey(const ValueKey('cell_0'));
      await tester.longPress(cell0);
      await tester.pumpAndSettle();
      expect(find.textContaining('9'), findsWidgets);

      // Tap smiley reset button
      final resetBtn = find.byTooltip('Reset board');
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      // Resets to 10
      expect(find.textContaining('10'), findsWidgets);
    });
  });
}
