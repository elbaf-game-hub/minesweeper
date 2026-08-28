# 04 — Logic

> The engine lives in `lib/src/minesweeper_state.dart`. **No imports of
> `package:flutter/*` allowed in this file.** The page imports the
> state, not the other way around.

## Class diagram

```
minesweeper_state.dart (pure Dart)
  └── classes listed below
minesweeper_page.dart (Flutter)
  └── owns the State subclass that wraps minesweeper_state
```

## Classes

### `Cell`

Immutable: bool isMine, bool isRevealed, bool isFlagged, int adjacentMines

### `MinesweeperStatus`

enum { idle, playing, won, lost }

### `Difficulty`

enum { beginner, intermediate, expert } with rows/cols/mines

### `MinesweeperState`

Owns int rows, cols, mineCount, List<Cell> cells (row-major), MinesweeperStatus status, Difficulty difficulty, int flagsPlanted, Duration elapsed. Methods: reveal(int index), toggleFlag(int), chord(int), reset(Difficulty).

### `BoardGenerator`

Generates the board with first-click safety: place mines, then if the first-clicked cell is a mine or its neighbors contain >0 mines, regenerate.

## Hard rules

1. **No `Widget` or `BuildContext` references** in the state file.
   If a UI helper is needed, put it in `*_page.dart`.
2. **No `import 'package:flutter/...'`** in the state file.
   Use only `dart:core`, `dart:math`, `dart:collection`.
3. **Constructor takes everything it needs** — no global state.
   The page passes initial values and listens via `Stream` or
   `Listenable` if needed.
4. **Methods return new state, not mutate** when possible. For
   performance-critical loops (e.g. 2048 slide), in-place mutation
   is OK as long as the previous state is captured for undo.
5. **Seedable RNG** for any shuffle/random. Use `Random(seed)` so
   tests can be deterministic.

## Integration with the page

```dart
class MinesweeperPage extends StatefulWidget {{
  const MinesweeperPage({{super.key}});
  @override
  State<MinesweeperPage> createState() => _MinesweeperPageState();
}}

class _MinesweeperPageState extends State<MinesweeperPage> {{
  late MinesweeperState _state;

  @override
  void initState() {{
    super.initState();
    _state = MinesweeperState.initial();
  }}

  void _onAction(...) {{
    setState(() {{
      _state = _state.copyWith(...);
    }});
    SfxPlayer.instance.play('tap');
  }}

  @override
  Widget build(BuildContext context) => /* see 05-ui.md */;
}}
```
