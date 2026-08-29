import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:minesweeper/minesweeper.dart';

void main() {
  group('MinesweeperState Unit Tests', () {
    test('Cell model equality, copyWith, hashCode, and toString', () {
      const cell1 = Cell();
      expect(cell1.isMine, isFalse);
      expect(cell1.isRevealed, isFalse);
      expect(cell1.isFlagged, isFalse);
      expect(cell1.adjacentMines, 0);

      final cell2 = cell1.copyWith(
        isMine: true,
        isRevealed: true,
        isFlagged: true,
        adjacentMines: 3,
      );
      expect(cell2.isMine, isTrue);
      expect(cell2.isRevealed, isTrue);
      expect(cell2.isFlagged, isTrue);
      expect(cell2.adjacentMines, 3);
      expect(cell2.toString(), contains('Cell('));

      final cell3 = cell1.copyWith(
        isMine: true,
        isRevealed: true,
        isFlagged: true,
        adjacentMines: 3,
      );
      expect(cell2, equals(cell3));
      expect(cell2.hashCode, equals(cell3.hashCode));
      expect(cell1 == cell2, isFalse);
    });

    test('Initial state creates clean board for beginner difficulty', () {
      final state = MinesweeperState.initial(difficulty: Difficulty.beginner);
      expect(state.rows, 9);
      expect(state.cols, 9);
      expect(state.mineCount, 10);
      expect(state.totalCells, 81);
      expect(state.cells.length, 81);
      expect(state.status, MinesweeperStatus.idle);
      expect(state.difficulty, Difficulty.beginner);
      expect(state.flagsPlanted, 0);
      expect(state.remainingMines, 10);
      expect(state.revealedCount, 0);
      expect(state.nonMineCount, 71);
      expect(state.isGameOver, isFalse);
      expect(state.isInitialized, isFalse);
      expect(state.elapsed, Duration.zero);
      expect(state.fatalIndex, isNull);
    });

    test('BoardGenerator: first-clicked cell is never a mine and has 0 adjacent mines', () {
      final rng = Random(12345);
      for (var i = 0; i < 50; i++) {
        final clickIndex = rng.nextInt(81);
        final cells = BoardGenerator.generate(
          rows: 9,
          cols: 9,
          mineCount: 10,
          firstClickIndex: clickIndex,
          random: rng,
        );

        expect(cells[clickIndex].isMine, isFalse);
        expect(cells[clickIndex].adjacentMines, 0);

        final r = clickIndex ~/ 9;
        final c = clickIndex % 9;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (nr >= 0 && nr < 9 && nc >= 0 && nc < 9) {
              expect(cells[nr * 9 + nc].isMine, isFalse,
                  reason: 'Neighbor ($nr, $nc) around click ($r, $c) should not be mine');
            }
          }
        }
      }
    });

    test('Adjacency count is correct on a hand-built 5x5 board', () {
      // 5x5 board layout:
      // M . . . .
      // . . M . .
      // . . . . .
      // . M . M .
      // . . . . M
      final mineIndices = {0, 7, 16, 18, 24};
      final cells = List<Cell>.generate(25, (i) {
        final isMine = mineIndices.contains(i);
        return Cell(isMine: isMine);
      });

      // Calculate adjacencies manually
      final computedCells = List<Cell>.generate(25, (i) {
        if (cells[i].isMine) return cells[i];
        final r = i ~/ 5;
        final c = i % 5;
        var count = 0;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            if (dr == 0 && dc == 0) continue;
            final nr = r + dr;
            final nc = c + dc;
            if (nr >= 0 && nr < 5 && nc >= 0 && nc < 5) {
              if (mineIndices.contains(nr * 5 + nc)) count++;
            }
          }
        }
        return cells[i].copyWith(adjacentMines: count);
      });

      final state = MinesweeperState.fromCells(
        rows: 5,
        cols: 5,
        mineCount: 5,
        cells: computedCells,
      );

      // Cell at index 1 (row 0, col 1): neighbors are index 0(M), 7(M), 6, 2 -> 2 mines
      expect(state.cells[1].adjacentMines, 2);
      // Cell at index 6 (row 1, col 1): neighbors are 0(M), 1, 2, 5, 7(M), 10, 11, 12 -> 2 mines
      expect(state.cells[6].adjacentMines, 2);
      // Cell at index 12 (row 2, col 2): neighbors are 6, 7(M), 8, 11, 13, 16(M), 17, 18(M) -> 3 mines
      expect(state.cells[12].adjacentMines, 3);
    });

    test('Flood-fill on empty cell reveals connected empty and boundary numbered cells', () {
      // 3x3 board:
      // . . .
      // . . 1
      // . 1 M  (Mine at (2,2) = index 8)
      final cells = [
        const Cell(adjacentMines: 0), // (0,0) - 0
        const Cell(adjacentMines: 0), // (0,1) - 0
        const Cell(adjacentMines: 0), // (0,2) - 0
        const Cell(adjacentMines: 0), // (1,0) - 0
        const Cell(adjacentMines: 1), // (1,1) - 1
        const Cell(adjacentMines: 1), // (1,2) - 1
        const Cell(adjacentMines: 0), // (2,0) - 0
        const Cell(adjacentMines: 1), // (2,1) - 1
        const Cell(isMine: true, adjacentMines: 0), // (2,2) - M
      ];

      var state = MinesweeperState.fromCells(
        rows: 3,
        cols: 3,
        mineCount: 1,
        cells: cells,
      );

      // Reveal at top-left (0,0)
      state = state.reveal(0);

      // Win condition triggered since all 8 non-mine cells are connected and revealed!
      expect(state.status, MinesweeperStatus.won);
      expect(state.revealedCount, 8);
      // Mine at 8 is auto-flagged on win
      expect(state.cells[8].isFlagged, isTrue);
    });

    test('toggleFlag toggles isFlagged and reveal on flagged cell is a no-op', () {
      var state = MinesweeperState.initial();
      state = state.toggleFlag(5);
      expect(state.cells[5].isFlagged, isTrue);
      expect(state.flagsPlanted, 1);
      expect(state.remainingMines, 9);
      expect(state.status, MinesweeperStatus.playing);

      // Attempt to reveal flagged cell -> must be no-op
      final unchangedState = state.reveal(5);
      expect(unchangedState.cells[5].isRevealed, isFalse);
      expect(unchangedState.status, MinesweeperStatus.playing);

      // Toggle off flag
      state = state.toggleFlag(5);
      expect(state.cells[5].isFlagged, isFalse);
      expect(state.flagsPlanted, 0);
      expect(state.remainingMines, 10);
    });

    test('Chord on a numbered cell with matching flag count reveals unflagged neighbors', () {
      // 3x3 board:
      // M 1 .
      // 1 1 .
      // . . .
      final cells = [
        const Cell(isMine: true, adjacentMines: 0), // 0: M
        const Cell(adjacentMines: 1, isRevealed: true), // 1: 1 (revealed)
        const Cell(adjacentMines: 0), // 2: 0
        const Cell(adjacentMines: 1), // 3: 1
        const Cell(adjacentMines: 1), // 4: 1
        const Cell(adjacentMines: 0), // 5: 0
        const Cell(adjacentMines: 0), // 6: 0
        const Cell(adjacentMines: 0), // 7: 0
        const Cell(adjacentMines: 0), // 8: 0
      ];

      var state = MinesweeperState.fromCells(
        rows: 3,
        cols: 3,
        mineCount: 1,
        cells: cells,
        status: MinesweeperStatus.playing,
      );

      // Flag the mine at 0
      state = state.toggleFlag(0);
      expect(state.cells[0].isFlagged, isTrue);

      // Chord on cell 1 (adjacentMines = 1, adjacent flagged = 1)
      state = state.chord(1);

      // Neighbors of 1: 0 (flagged), 2, 3, 4.
      // 2, 3, 4 should now be revealed!
      expect(state.cells[2].isRevealed, isTrue);
      expect(state.cells[3].isRevealed, isTrue);
      expect(state.cells[4].isRevealed, isTrue);
    });

    test('Chord on a numbered cell with wrong flag count is a no-op', () {
      final cells = [
        const Cell(isMine: true),
        const Cell(adjacentMines: 2, isRevealed: true),
        const Cell(isMine: true),
        const Cell(adjacentMines: 2),
        const Cell(adjacentMines: 2),
        const Cell(adjacentMines: 2),
      ];

      final state = MinesweeperState.fromCells(
        rows: 2,
        cols: 3,
        mineCount: 2,
        cells: cells,
        status: MinesweeperStatus.playing,
      );

      // No flags set, so flagCount (0) != adjacentMines (2)
      final afterChord = state.chord(1);
      expect(afterChord, equals(state));
    });

    test('Chord on wrongly flagged cell reveals mine and triggers loss', () {
      // 3x3 board:
      // M 1 .
      // 1 1 .
      // . . .
      final cells = [
        const Cell(isMine: true), // 0: M
        const Cell(adjacentMines: 1, isRevealed: true), // 1: 1 (revealed)
        const Cell(adjacentMines: 0), // 2: 0
        const Cell(adjacentMines: 1), // 3: 1
        const Cell(adjacentMines: 1), // 4: 1
        const Cell(adjacentMines: 0), // 5: 0
        const Cell(adjacentMines: 0), // 6: 0
        const Cell(adjacentMines: 0), // 7: 0
        const Cell(adjacentMines: 0), // 8: 0
      ];

      var state = MinesweeperState.fromCells(
        rows: 3,
        cols: 3,
        mineCount: 1,
        cells: cells,
        status: MinesweeperStatus.playing,
      );

      // Wrongly flag cell 2 instead of cell 0
      state = state.toggleFlag(2);

      // Chord on cell 1 -> reveals unflagged neighbors 0, 3, 4. Since 0 is a mine -> LOST!
      state = state.chord(1);
      expect(state.status, MinesweeperStatus.lost);
      expect(state.fatalIndex, 0);
      expect(state.cells[0].isRevealed, isTrue);
    });

    test('Lose when a mine is revealed directly; all mines become visible', () {
      final cells = [
        const Cell(isMine: true),
        const Cell(adjacentMines: 2),
        const Cell(isMine: true),
        const Cell(adjacentMines: 2),
      ];

      var state = MinesweeperState.fromCells(
        rows: 2,
        cols: 2,
        mineCount: 2,
        cells: cells,
        status: MinesweeperStatus.playing,
      );

      state = state.reveal(0);
      expect(state.status, MinesweeperStatus.lost);
      expect(state.fatalIndex, 0);
      expect(state.cells[0].isRevealed, isTrue);
      expect(state.cells[2].isRevealed, isTrue); // other mine also revealed
    });

    test('Difficulty changes reset the board properly', () {
      var state = MinesweeperState.initial(difficulty: Difficulty.beginner);
      expect(state.difficulty, Difficulty.beginner);

      state = state.reset(difficulty: Difficulty.intermediate);
      expect(state.difficulty, Difficulty.intermediate);
      expect(state.rows, 16);
      expect(state.cols, 16);
      expect(state.mineCount, 40);
      expect(state.totalCells, 256);

      state = state.reset(difficulty: Difficulty.expert);
      expect(state.difficulty, Difficulty.expert);
      expect(state.rows, 16);
      expect(state.cols, 30);
      expect(state.mineCount, 99);
      expect(state.totalCells, 480);
    });

    test('Timer ticks only when playing', () {
      var state = MinesweeperState.initial();
      state = state.tickElapsed(const Duration(seconds: 1));
      expect(state.elapsed, Duration.zero); // idle, does not tick

      state = state.copyWith(status: MinesweeperStatus.playing);
      state = state.tickElapsed(const Duration(seconds: 1));
      expect(state.elapsed, const Duration(seconds: 1));

      state = state.copyWith(status: MinesweeperStatus.won);
      state = state.tickElapsed(const Duration(seconds: 1));
      expect(state.elapsed, const Duration(seconds: 1)); // won, does not tick
    });

    test('Edge cases: out of bounds indices and post-game actions', () {
      var state = MinesweeperState.initial();
      expect(state.reveal(-1), equals(state));
      expect(state.reveal(100), equals(state));
      expect(state.toggleFlag(-1), equals(state));
      expect(state.toggleFlag(100), equals(state));
      expect(state.chord(-1), equals(state));
      expect(state.chord(100), equals(state));

      // After game won
      state = state.copyWith(status: MinesweeperStatus.won);
      expect(state.reveal(0), equals(state));
      expect(state.toggleFlag(0), equals(state));
      expect(state.chord(0), equals(state));

      // After game lost
      state = state.copyWith(status: MinesweeperStatus.lost);
      expect(state.reveal(0), equals(state));
      expect(state.toggleFlag(0), equals(state));
      expect(state.chord(0), equals(state));
    });

    test('State equality and copyWith', () {
      final state1 = MinesweeperState.initial();
      final state2 = state1.copyWith();
      expect(state1, equals(state2));
      expect(state1.hashCode, equals(state2.hashCode));
    });
  });
}
