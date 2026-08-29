import 'dart:collection';
import 'dart:math';

/// Game status states for Minesweeper.
enum MinesweeperStatus {
  idle,
  playing,
  won,
  lost,
}

/// Standard difficulty presets for Minesweeper.
enum Difficulty {
  beginner(9, 9, 10),
  intermediate(16, 16, 40),
  expert(16, 30, 99);

  const Difficulty(this.rows, this.cols, this.mines);

  final int rows;
  final int cols;
  final int mines;

  int get totalCells => rows * cols;
}

/// Immutable representation of an individual grid cell.
class Cell {
  const Cell({
    this.isMine = false,
    this.isRevealed = false,
    this.isFlagged = false,
    this.adjacentMines = 0,
  });

  final bool isMine;
  final bool isRevealed;
  final bool isFlagged;
  final int adjacentMines;

  Cell copyWith({
    bool? isMine,
    bool? isRevealed,
    bool? isFlagged,
    int? adjacentMines,
  }) {
    return Cell(
      isMine: isMine ?? this.isMine,
      isRevealed: isRevealed ?? this.isRevealed,
      isFlagged: isFlagged ?? this.isFlagged,
      adjacentMines: adjacentMines ?? this.adjacentMines,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Cell &&
          runtimeType == other.runtimeType &&
          isMine == other.isMine &&
          isRevealed == other.isRevealed &&
          isFlagged == other.isFlagged &&
          adjacentMines == other.adjacentMines;

  @override
  int get hashCode => Object.hash(isMine, isRevealed, isFlagged, adjacentMines);

  @override
  String toString() =>
      'Cell(mine: $isMine, rev: $isRevealed, flag: $isFlagged, adj: $adjacentMines)';
}

/// Board generator providing first-click safety guarantees.
class BoardGenerator {
  const BoardGenerator._();

  /// Generates a list of [Cell] objects where [firstClickIndex] is guaranteed
  /// to have 0 adjacent mines (and not be a mine itself) when possible.
  static List<Cell> generate({
    required int rows,
    required int cols,
    required int mineCount,
    required int firstClickIndex,
    Random? random,
  }) {
    final rng = random ?? Random();
    final total = rows * cols;
    final clampedMines = mineCount.clamp(0, total);

    // Calculate the safe zone around the first clicked cell
    final safeZone = <int>{firstClickIndex};
    final firstRow = firstClickIndex ~/ cols;
    final firstCol = firstClickIndex % cols;

    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final r = firstRow + dr;
        final c = firstCol + dc;
        if (r >= 0 && r < rows && c >= 0 && c < cols) {
          safeZone.add(r * cols + c);
        }
      }
    }

    // Candidate indices outside the safe zone
    final available = <int>[];
    for (var i = 0; i < total; i++) {
      if (!safeZone.contains(i)) {
        available.add(i);
      }
    }

    final minePositions = <int>{};
    if (clampedMines <= available.length) {
      // We can satisfy the 0-adjacent first click guarantee
      available.shuffle(rng);
      minePositions.addAll(available.take(clampedMines));
    } else {
      // If mine count exceeds non-safe cells, exclude only the clicked cell itself
      final fallbackAvailable = <int>[];
      for (var i = 0; i < total; i++) {
        if (i != firstClickIndex) {
          fallbackAvailable.add(i);
        }
      }
      fallbackAvailable.shuffle(rng);
      minePositions.addAll(
        fallbackAvailable.take(clampedMines.clamp(0, total - 1)),
      );
    }

    // Compute adjacency counts for all cells
    final cells = List<Cell>.generate(total, (index) {
      final isMine = minePositions.contains(index);
      return Cell(isMine: isMine);
    });

    for (var i = 0; i < total; i++) {
      if (cells[i].isMine) continue;
      final r = i ~/ cols;
      final c = i % cols;
      var count = 0;
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = r + dr;
          final nc = c + dc;
          if (nr >= 0 && nr < rows && nc >= 0 && nc < cols) {
            if (cells[nr * cols + nc].isMine) {
              count++;
            }
          }
        }
      }
      cells[i] = cells[i].copyWith(adjacentMines: count);
    }

    return cells;
  }
}

/// Pure-Dart Minesweeper state engine.
class MinesweeperState {
  const MinesweeperState({
    required this.rows,
    required this.cols,
    required this.mineCount,
    required this.cells,
    required this.status,
    required this.difficulty,
    required this.flagsPlanted,
    required this.elapsed,
    this.fatalIndex,
    this.isInitialized = false,
  });

  final int rows;
  final int cols;
  final int mineCount;
  final List<Cell> cells;
  final MinesweeperStatus status;
  final Difficulty difficulty;
  final int flagsPlanted;
  final Duration elapsed;
  final int? fatalIndex;
  final bool isInitialized;

  /// Creates a clean initial state for the given difficulty.
  factory MinesweeperState.initial({
    Difficulty difficulty = Difficulty.beginner,
  }) {
    final total = difficulty.rows * difficulty.cols;
    return MinesweeperState(
      rows: difficulty.rows,
      cols: difficulty.cols,
      mineCount: difficulty.mines,
      cells: List<Cell>.filled(total, const Cell()),
      status: MinesweeperStatus.idle,
      difficulty: difficulty,
      flagsPlanted: 0,
      elapsed: Duration.zero,
      isInitialized: false,
    );
  }

  /// Creates a state from a pre-configured list of cells (useful for custom boards and testing).
  factory MinesweeperState.fromCells({
    required int rows,
    required int cols,
    required int mineCount,
    required List<Cell> cells,
    MinesweeperStatus status = MinesweeperStatus.playing,
    Difficulty difficulty = Difficulty.beginner,
    int flagsPlanted = 0,
    Duration elapsed = Duration.zero,
    int? fatalIndex,
    bool isInitialized = true,
  }) {
    return MinesweeperState(
      rows: rows,
      cols: cols,
      mineCount: mineCount,
      cells: List<Cell>.unmodifiable(cells),
      status: status,
      difficulty: difficulty,
      flagsPlanted: flagsPlanted,
      elapsed: elapsed,
      fatalIndex: fatalIndex,
      isInitialized: isInitialized,
    );
  }

  int get totalCells => rows * cols;
  int get remainingMines => mineCount - flagsPlanted;
  int get revealedCount => cells.where((c) => c.isRevealed).length;
  int get nonMineCount => totalCells - mineCount;
  bool get isGameOver =>
      status == MinesweeperStatus.won || status == MinesweeperStatus.lost;

  int rowOf(int index) => index ~/ cols;
  int colOf(int index) => index % cols;
  int indexAt(int row, int col) => row * cols + col;
  bool isValidCoord(int row, int col) =>
      row >= 0 && row < rows && col >= 0 && col < cols;

  /// Returns indices of the 8 neighbors around [index].
  List<int> neighborsOf(int index) {
    final r = rowOf(index);
    final c = colOf(index);
    final neighbors = <int>[];
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final nr = r + dr;
        final nc = c + dc;
        if (isValidCoord(nr, nc)) {
          neighbors.add(indexAt(nr, nc));
        }
      }
    }
    return neighbors;
  }

  /// Reveals the cell at [index]. If this is the first click, generates
  /// the board ensuring [index] has 0 adjacent mines.
  MinesweeperState reveal(int index, {Random? random}) {
    if (isGameOver || index < 0 || index >= totalCells) {
      return this;
    }

    if (cells[index].isFlagged || cells[index].isRevealed) {
      return this;
    }

    var workingCells = cells;
    var initialized = isInitialized;

    if (!initialized) {
      final generated = BoardGenerator.generate(
        rows: rows,
        cols: cols,
        mineCount: mineCount,
        firstClickIndex: index,
        random: random,
      );
      workingCells = List<Cell>.generate(totalCells, (i) {
        if (cells[i].isFlagged) {
          return generated[i].copyWith(isFlagged: true);
        }
        return generated[i];
      });
      initialized = true;
    }

    final targetCell = workingCells[index];
    if (targetCell.isRevealed || targetCell.isFlagged) {
      return this;
    }

    // Hit a mine -> Game lost
    if (targetCell.isMine) {
      final updated = List<Cell>.generate(totalCells, (i) {
        final c = workingCells[i];
        if (c.isMine) {
          return c.copyWith(isRevealed: true);
        }
        return c;
      });
      return copyWith(
        cells: updated,
        status: MinesweeperStatus.lost,
        fatalIndex: index,
        isInitialized: initialized,
      );
    }

    // Safe cell -> Reveal and perform 8-way flood fill if adjacentMines == 0
    final updated = List<Cell>.from(workingCells);
    final queue = Queue<int>();
    final visited = <int>{};

    queue.add(index);
    visited.add(index);

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final cell = updated[cur];

      if (cell.isFlagged || cell.isMine) continue;

      updated[cur] = cell.copyWith(isRevealed: true);

      if (cell.adjacentMines == 0) {
        for (final n in neighborsOf(cur)) {
          if (!visited.contains(n)) {
            visited.add(n);
            final neighborCell = updated[n];
            if (!neighborCell.isRevealed &&
                !neighborCell.isFlagged &&
                !neighborCell.isMine) {
              queue.add(n);
            }
          }
        }
      }
    }

    // Check win condition
    final revealedSafe = updated.where((c) => c.isRevealed && !c.isMine).length;
    if (revealedSafe == nonMineCount) {
      // Auto-flag all mines on victory
      final wonCells = List<Cell>.generate(totalCells, (i) {
        final c = updated[i];
        if (c.isMine) {
          return c.copyWith(isFlagged: true);
        }
        return c;
      });
      return copyWith(
        cells: wonCells,
        status: MinesweeperStatus.won,
        flagsPlanted: mineCount,
        isInitialized: initialized,
      );
    }

    return copyWith(
      cells: updated,
      status: MinesweeperStatus.playing,
      isInitialized: initialized,
    );
  }

  /// Toggles the flag on an unrevealed cell at [index].
  MinesweeperState toggleFlag(int index) {
    if (isGameOver || index < 0 || index >= totalCells) {
      return this;
    }

    final cell = cells[index];
    if (cell.isRevealed) {
      return this;
    }

    final newFlag = !cell.isFlagged;
    final updated = List<Cell>.from(cells);
    updated[index] = cell.copyWith(isFlagged: newFlag);

    final newFlagsCount = flagsPlanted + (newFlag ? 1 : -1);

    return copyWith(
      cells: updated,
      flagsPlanted: newFlagsCount,
      status: status == MinesweeperStatus.idle
          ? MinesweeperStatus.playing
          : status,
    );
  }

  /// Executes a chord on a revealed cell with number > 0.
  /// If the number of adjacent flags equals [adjacentMines], reveals all unflagged neighbors.
  MinesweeperState chord(int index) {
    if (status != MinesweeperStatus.playing ||
        index < 0 ||
        index >= totalCells) {
      return this;
    }

    final cell = cells[index];
    if (!cell.isRevealed || cell.adjacentMines == 0) {
      return this;
    }

    final neighbors = neighborsOf(index);
    var flaggedCount = 0;
    for (final n in neighbors) {
      if (cells[n].isFlagged) {
        flaggedCount++;
      }
    }

    if (flaggedCount != cell.adjacentMines) {
      return this;
    }

    final unflaggedNeighbors = neighbors
        .where((n) => !cells[n].isFlagged && !cells[n].isRevealed)
        .toList();
    if (unflaggedNeighbors.isEmpty) {
      return this;
    }

    // Check if any unflagged neighbor is a mine
    final hitMine = unflaggedNeighbors.where((n) => cells[n].isMine).toList();
    if (hitMine.isNotEmpty) {
      final fatal = hitMine.first;
      final updated = List<Cell>.generate(totalCells, (i) {
        final c = cells[i];
        if (c.isMine) {
          return c.copyWith(isRevealed: true);
        }
        return c;
      });
      return copyWith(
        cells: updated,
        status: MinesweeperStatus.lost,
        fatalIndex: fatal,
      );
    }

    // Reveal safe neighbors with flood fill
    final updated = List<Cell>.from(cells);
    final queue = Queue<int>();
    final visited = <int>{};

    for (final n in unflaggedNeighbors) {
      queue.add(n);
      visited.add(n);
    }

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final c = updated[cur];

      if (c.isFlagged || c.isMine) continue;

      updated[cur] = c.copyWith(isRevealed: true);

      if (c.adjacentMines == 0) {
        for (final n in neighborsOf(cur)) {
          if (!visited.contains(n)) {
            visited.add(n);
            final neighborCell = updated[n];
            if (!neighborCell.isRevealed &&
                !neighborCell.isFlagged &&
                !neighborCell.isMine) {
              queue.add(n);
            }
          }
        }
      }
    }

    // Check win condition
    final revealedSafe = updated.where((c) => c.isRevealed && !c.isMine).length;
    if (revealedSafe == nonMineCount) {
      final wonCells = List<Cell>.generate(totalCells, (i) {
        final c = updated[i];
        if (c.isMine) {
          return c.copyWith(isFlagged: true);
        }
        return c;
      });
      return copyWith(
        cells: wonCells,
        status: MinesweeperStatus.won,
        flagsPlanted: mineCount,
      );
    }

    return copyWith(
      cells: updated,
      status: MinesweeperStatus.playing,
    );
  }

  /// Increments elapsed time while in playing state.
  MinesweeperState tickElapsed(Duration delta) {
    if (status == MinesweeperStatus.playing) {
      return copyWith(elapsed: elapsed + delta);
    }
    return this;
  }

  /// Resets the game to initial state with specified or existing difficulty.
  MinesweeperState reset({Difficulty? difficulty}) {
    return MinesweeperState.initial(
      difficulty: difficulty ?? this.difficulty,
    );
  }

  MinesweeperState copyWith({
    int? rows,
    int? cols,
    int? mineCount,
    List<Cell>? cells,
    MinesweeperStatus? status,
    Difficulty? difficulty,
    int? flagsPlanted,
    Duration? elapsed,
    int? fatalIndex,
    bool? isInitialized,
  }) {
    return MinesweeperState(
      rows: rows ?? this.rows,
      cols: cols ?? this.cols,
      mineCount: mineCount ?? this.mineCount,
      cells: cells ?? this.cells,
      status: status ?? this.status,
      difficulty: difficulty ?? this.difficulty,
      flagsPlanted: flagsPlanted ?? this.flagsPlanted,
      elapsed: elapsed ?? this.elapsed,
      fatalIndex: fatalIndex ?? this.fatalIndex,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MinesweeperState &&
          runtimeType == other.runtimeType &&
          rows == other.rows &&
          cols == other.cols &&
          mineCount == other.mineCount &&
          status == other.status &&
          difficulty == other.difficulty &&
          flagsPlanted == other.flagsPlanted &&
          elapsed == other.elapsed &&
          fatalIndex == other.fatalIndex &&
          isInitialized == other.isInitialized;

  @override
  int get hashCode => Object.hash(
        rows,
        cols,
        mineCount,
        status,
        difficulty,
        flagsPlanted,
        elapsed,
        fatalIndex,
        isInitialized,
      );
}
