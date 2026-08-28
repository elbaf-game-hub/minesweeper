# 02 — Assets

All assets come from `package:game_assets`. The module declares a
path-dependency on it in `pubspec.yaml`. The wrapper's `game_assets`
package owns the actual files.

## Source of truth

- **Declarative YAML**: `game_hub_core/game_assets/tool/definitions/minesweeper.yaml`
- **Procedural Python**: `game_hub_core/game_assets/tool/generate_tiles.py`
- **Regenerate**:
  ```bash
  cd game_hub_core/game_assets
  python3 tool/generate_svgs.py
  python3 tool/generate_tiles.py
  ```

## Core SVG assets

These are the visual primitives the page must reference. The table
maps each to a file under `game_assets/assets/svg/minesweeper/`.

| File | Size | Purpose |
| --- | --- | --- |
| `cell_hidden.svg` | 32x32 | Unrevealed cell with 3D bevel |
| `cell_revealed.svg` | 32x32 | Empty revealed cell |
| `cell_flag.svg` | 32x32 | Flagged cell |
| `cell_mine.svg` | 32x32 | Revealed mine (game-over state) |
| `cell_mine_red.svg` | 32x32 | The mine that ended the game (red bg) |

## Fonts

System default.

## How the page loads an asset

```dart
import 'package:flutter_svg/flutter_svg.dart';

SvgPicture.asset(
  'assets/svg/minesweeper/<file>.svg',
  package: 'game_assets',
  width: 48,
)
```

## Asset budget

- **Hard cap**: total `assets/` in this module ≤ 200 KB
  (CI step in `game_hub_wrapper/.github/workflows/ci.yml`).
- This module's known usage: see sizes in the table above.
