# 06 — Tests

Two test files: `test/minesweeper_state_test.dart` (engine) and
`test/minesweeper_widget_test.dart` (page).

## Engine tests (state)

> Target: ≥90% line coverage on `lib/src/minesweeper_state.dart`.

1. BoardGenerator: first-clicked cell is never a mine
2. BoardGenerator: first-clicked cell has 0 adjacent mines (flood-fill ready)
3. Adjacency count is correct on a hand-built 5×5 board
4. Flood-fill on empty cell reveals connected empty + boundary numbered cells
5. toggleFlag toggles isFlagged; revealing a flagged cell is a no-op
6. Chord on a numbered cell with matching flag count reveals only unflagged neighbors
7. Chord on a numbered cell with wrong flag count is a no-op (no flood-fill)
8. Win when all non-mine cells are revealed
9. Lose when a mine is revealed; all mines become visible
10. Difficulty changes reset the board
11. Widget test: 9×9/10 board renders 81 cells

## Widget tests (page)

A minimal smoke test that the page renders and the primary
interaction works:

```dart
// test/minesweeper_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minesweeper/minesweeper.dart';

void main() {
  testWidgets('Minesweeper page renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MinesweeperPage()));
    expect(find.byType(MinesweeperPage), findsOneWidget);
  });
}
```

## Coverage bar

```bash
cd game_hub_modules/minesweeper
flutter test --coverage
# open coverage/lcov-report.html
```

Required: lines covered on `lib/src/minesweeper_state.dart` ≥ 90%.
The CI step in the wrapper fails the build otherwise.

## What NOT to test

- Pure widget rendering details (e.g. "the title is centered").
- SFX firing (you'd have to mock `audioplayers`; not worth it).
- The `GameModule` descriptor — it's a static const.

## How to run a single test

```bash
flutter test test/minesweeper_state_test.dart --plain-name "tap places"
```
