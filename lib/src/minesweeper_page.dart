import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_assets/game_assets.dart';

import 'minesweeper_state.dart';

class MinesweeperPage extends StatefulWidget {
  const MinesweeperPage({super.key});

  @override
  State<MinesweeperPage> createState() => _MinesweeperPageState();
}

class _MinesweeperPageState extends State<MinesweeperPage> {
  late MinesweeperState _state;
  Timer? _timer;
  bool _dialogShown = false;

  static const _numberColors = <int, Color>{
    1: Color(0xFF1976D2), // Blue
    2: Color(0xFF388E3C), // Green
    3: Color(0xFFD32F2F), // Red
    4: Color(0xFF512DA8), // Deep Purple
    5: Color(0xFF795548), // Brown
    6: Color(0xFF0097A7), // Teal
    7: Color(0xFF212121), // Dark
    8: Color(0xFF757575), // Grey
  };

  @override
  void initState() {
    super.initState();
    _state = MinesweeperState.initial();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_state.status == MinesweeperStatus.playing) {
        setState(() {
          _state = _state.tickElapsed(const Duration(seconds: 1));
        });
      }
    });
  }

  void _restart([Difficulty? difficulty]) {
    _dialogShown = false;
    setState(() {
      _state = _state.reset(difficulty: difficulty);
    });
  }

  void _onCellTap(int index) {
    if (_state.isGameOver) return;

    final cell = _state.cells[index];
    if (cell.isRevealed) {
      if (cell.adjacentMines > 0) {
        _onChord(index);
      }
      return;
    }

    if (cell.isFlagged) return;

    final newState = _state.reveal(index);

    setState(() {
      _state = newState;
    });

    _handlePostAction();
  }

  void _onCellLongPress(int index) {
    if (_state.isGameOver) return;

    final cell = _state.cells[index];
    if (cell.isRevealed) {
      if (cell.adjacentMines > 0) {
        _onChord(index);
      }
      return;
    }

    setState(() {
      _state = _state.toggleFlag(index);
    });
    SfxPlayer.instance.play('flag');
  }

  void _onChord(int index) {
    final newState = _state.chord(index);

    if (newState != _state) {
      setState(() {
        _state = newState;
      });

      if (newState.status == MinesweeperStatus.lost) {
        SfxPlayer.instance.play('lose');
        _checkShowEndDialog();
      } else if (newState.status == MinesweeperStatus.won) {
        SfxPlayer.instance.play('win');
        _checkShowEndDialog();
      } else {
        SfxPlayer.instance.play('chord');
      }
    }
  }

  void _handlePostAction() {
    if (_state.status == MinesweeperStatus.lost) {
      SfxPlayer.instance.play('lose');
      _checkShowEndDialog();
    } else if (_state.status == MinesweeperStatus.won) {
      SfxPlayer.instance.play('win');
      _checkShowEndDialog();
    } else {
      SfxPlayer.instance.play('reveal');
    }
  }

  void _checkShowEndDialog() {
    if (_dialogShown) return;
    _dialogShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_state.status == MinesweeperStatus.won) {
        _showVictoryDialog();
      } else if (_state.status == MinesweeperStatus.lost) {
        _showDefeatDialog();
      }
    });
  }

  void _showVictoryDialog() {
    final mins = _state.elapsed.inMinutes.toString().padLeft(2, '0');
    final secs = (_state.elapsed.inSeconds % 60).toString().padLeft(2, '0');

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.emoji_events, color: Colors.amber, size: 28),
            SizedBox(width: 8),
            Text('Victory!'),
          ],
        ),
        content: Text(
          'You cleared the minefield in $mins:$secs on ${_state.difficulty.name.toUpperCase()} difficulty!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _restart();
            },
            child: const Text('New Game'),
          ),
        ],
      ),
    );
  }

  void _showDefeatDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.dangerous, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('Game Over'),
          ],
        ),
        content: const Text(
          'You hit a mine! Better luck next time.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _restart();
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  IconData _smileyIcon() {
    switch (_state.status) {
      case MinesweeperStatus.won:
        return Icons.sentiment_very_satisfied_outlined;
      case MinesweeperStatus.lost:
        return Icons.sentiment_very_dissatisfied_outlined;
      case MinesweeperStatus.idle:
      case MinesweeperStatus.playing:
        return Icons.sentiment_satisfied_alt_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildGameTheme(Brightness.light),
      child: Scaffold(
        appBar: GameAppBar(
          title: 'Minesweeper',
          score: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Mine counter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flag, color: Colors.redAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${_state.remainingMines}'.padLeft(3, ' '),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Smiley button
              IconButton(
                tooltip: 'Reset board',
                icon: Icon(_smileyIcon(), size: 28),
                onPressed: () => _restart(),
              ),
              const SizedBox(width: 8),
              // Timer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer, color: Colors.redAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_state.elapsed),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          onRestart: () => _restart(),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Difficulty Selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<Difficulty>(
                  segments: const [
                    ButtonSegment(
                      value: Difficulty.beginner,
                      label: Text('Beginner'),
                    ),
                    ButtonSegment(
                      value: Difficulty.intermediate,
                      label: Text('Medium'),
                    ),
                    ButtonSegment(
                      value: Difficulty.expert,
                      label: Text('Expert'),
                    ),
                  ],
                  selected: {_state.difficulty},
                  onSelectionChanged: (selected) {
                    if (selected.isNotEmpty) {
                      _restart(selected.first);
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
              // Board Area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Center(
                    child: _buildBoard(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoard(BuildContext context) {
    if (_state.difficulty == Difficulty.beginner) {
      // 9x9 grid fits comfortably in aspect ratio
      return AspectRatio(
        aspectRatio: _state.cols / _state.rows,
        child: Container(
          decoration: BoxDecoration(
            color: GameTokens.boardDark,
            borderRadius: BorderRadius.circular(GameTokens.radiusMd),
            border: Border.all(color: Colors.grey.shade400, width: 2),
          ),
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cellSize = constraints.maxWidth / _state.cols;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _state.totalCells,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _state.cols,
                  mainAxisSpacing: 1,
                  crossAxisSpacing: 1,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) => _buildCell(index, cellSize),
              );
            },
          ),
        ),
      );
    }

    // Intermediate / Expert: Interactive zoomable/scrollable board
    return InteractiveViewer(
      constrained: false,
      minScale: 0.4,
      maxScale: 2.5,
      child: Container(
        decoration: BoxDecoration(
          color: GameTokens.boardDark,
          borderRadius: BorderRadius.circular(GameTokens.radiusMd),
          border: Border.all(color: Colors.grey.shade400, width: 2),
        ),
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: _state.cols * 32.0,
          height: _state.rows * 32.0,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _state.totalCells,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _state.cols,
              mainAxisSpacing: 1,
              crossAxisSpacing: 1,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) => _buildCell(index, 32.0),
          ),
        ),
      ),
    );
  }

  Widget _buildCell(int index, double size) {
    final cell = _state.cells[index];
    final row = _state.rowOf(index);
    final col = _state.colOf(index);

    String assetName;
    if (cell.isRevealed) {
      if (cell.isMine) {
        if (_state.fatalIndex == index) {
          assetName = 'cell_mine_red.svg';
        } else {
          assetName = 'cell_mine.svg';
        }
      } else {
        assetName = 'cell_revealed.svg';
      }
    } else {
      if (cell.isFlagged) {
        assetName = 'cell_flag.svg';
      } else {
        assetName = 'cell_hidden.svg';
      }
    }

    final semanticLabel = cell.isRevealed
        ? (cell.isMine
            ? 'Mine at row $row, column $col'
            : (cell.adjacentMines > 0
                ? '${cell.adjacentMines} adjacent mines at row $row, column $col'
                : 'Empty revealed cell at row $row, column $col'))
        : (cell.isFlagged
            ? 'Flagged cell at row $row, column $col'
            : 'Hidden cell at row $row, column $col');

    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        key: ValueKey('cell_$index'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _onCellTap(index),
        onLongPress: () => _onCellLongPress(index),
        child: Semantics(
          button: true,
          label: semanticLabel,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SvgPicture.asset(
                'assets/svg/minesweeper/$assetName',
                package: 'game_assets',
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholderBuilder: (context) =>
                    _buildFallbackCell(cell, index, size),
              ),
              if (cell.isRevealed && !cell.isMine && cell.adjacentMines > 0)
                Text(
                  '${cell.adjacentMines}',
                  style: TextStyle(
                    color: _numberColors[cell.adjacentMines] ?? Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.55,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackCell(Cell cell, int index, double size) {
    if (cell.isRevealed) {
      if (cell.isMine) {
        final isFatal = _state.fatalIndex == index;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isFatal ? const Color(0xFFE4536A) : const Color(0xFFD8D8D8),
            border: Border.all(color: Colors.grey.shade400, width: 0.5),
          ),
          child: Center(
            child: Container(
              width: size * 0.45,
              height: size * 0.45,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF1E1E1E),
              ),
            ),
          ),
        );
      } else {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFD8D8D8),
            border: Border.all(color: Colors.grey.shade400, width: 0.5),
          ),
        );
      }
    } else {
      if (cell.isFlagged) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFC0C0C0),
            border: Border(
              top: const BorderSide(color: Colors.white, width: 2),
              left: const BorderSide(color: Colors.white, width: 2),
              right: BorderSide(color: Colors.grey.shade700, width: 2),
              bottom: BorderSide(color: Colors.grey.shade700, width: 2),
            ),
          ),
          child: Center(
            child: Icon(
              Icons.flag,
              color: const Color(0xFFD32F2F),
              size: size * 0.6,
            ),
          ),
        );
      } else {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFC0C0C0),
            border: Border(
              top: const BorderSide(color: Colors.white, width: 2),
              left: const BorderSide(color: Colors.white, width: 2),
              right: BorderSide(color: Colors.grey.shade700, width: 2),
              bottom: BorderSide(color: Colors.grey.shade700, width: 2),
            ),
          ),
        );
      }
    }
  }
}
