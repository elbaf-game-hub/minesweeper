import 'dart:async';
import 'package:flutter/material.dart';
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

  static const _numberColors = <int, Color>{
    1: Color(0xFF38BDF8), // Light Sky Blue
    2: Color(0xFF34D399), // Emerald
    3: Color(0xFFF87171), // Coral Red
    4: Color(0xFFA855F7), // Purple
    5: Color(0xFFFBBF24), // Amber
    6: Color(0xFF22D3EE), // Cyan
    7: Color(0xFFF472B6), // Pink
    8: Color(0xFFFFFFFF), // White
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: buildGameTheme(Theme.of(context).brightness),
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9),
        appBar: GameAppBar(
          title: 'Minesweeper',
          score: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Mine counter capsule
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(GameTokens.radiusSm),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flag_rounded, color: Colors.redAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${_state.remainingMines}'.padLeft(3, '0'),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Smiley button
              IconButton(
                tooltip: 'Reset board',
                icon: Icon(_smileyIcon(), size: 26, color: Colors.amber),
                onPressed: () => _restart(),
              ),
              const SizedBox(width: 6),
              // Timer capsule
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(GameTokens.radiusSm),
                  border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: Colors.cyanAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_state.elapsed),
                      style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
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
              const SizedBox(height: 8),
              // Modern Difficulty Selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF030712),
                    borderRadius: BorderRadius.circular(GameTokens.radiusLg),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: Row(
                    children: [
                      _buildDifficultyTab('Beginner', Difficulty.beginner),
                      _buildDifficultyTab('Medium', Difficulty.intermediate),
                      _buildDifficultyTab('Expert', Difficulty.expert),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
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

  Widget _buildDifficultyTab(String label, Difficulty diff) {
    final isSelected = _state.difficulty == diff;
    return Expanded(
      child: GestureDetector(
        onTap: () => _restart(diff),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? GameTokens.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(GameTokens.radiusMd),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : Colors.white60,
                fontSize: 13,
              ),
            ),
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
            color: const Color(0xFF030712),
            borderRadius: BorderRadius.circular(GameTokens.radiusLg),
            border: Border.all(color: const Color(0xFF1E293B), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cellSize = constraints.maxWidth / _state.cols;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _state.totalCells,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _state.cols,
                  mainAxisSpacing: 3,
                  crossAxisSpacing: 3,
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
          color: const Color(0xFF030712),
          borderRadius: BorderRadius.circular(GameTokens.radiusLg),
          border: Border.all(color: const Color(0xFF1E293B), width: 2),
        ),
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: _state.cols * 34.0,
          height: _state.rows * 34.0,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _state.totalCells,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _state.cols,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) => _buildCell(index, 34.0),
          ),
        ),
      ),
    );
  }

  Widget _buildCell(int index, double size) {
    final cell = _state.cells[index];
    final row = _state.rowOf(index);
    final col = _state.colOf(index);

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
          child: _buildModernCellWidget(cell, index, size),
        ),
      ),
    );
  }

  Widget _buildModernCellWidget(Cell cell, int index, double size) {
    if (cell.isRevealed) {
      if (cell.isMine) {
        final isFatal = _state.fatalIndex == index;
        return Container(
          decoration: BoxDecoration(
            color: isFatal ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: isFatal ? Colors.white : Colors.redAccent.withValues(alpha: 0.5)),
          ),
          child: Center(
            child: Icon(
              Icons.brightness_7_rounded,
              color: isFatal ? Colors.white : const Color(0xFFEF4444),
              size: size * 0.65,
            ),
          ),
        );
      }

      // Empty or numbered revealed cell
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF1E293B), width: 0.5),
        ),
        child: Center(
          child: cell.adjacentMines > 0
              ? Text(
                  '${cell.adjacentMines}',
                  style: TextStyle(
                    color: _numberColors[cell.adjacentMines] ?? Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.55,
                  ),
                )
              : null,
        ),
      );
    }

    // Hidden or Flagged cell
    if (cell.isFlagged) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF334155), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.flag_rounded,
            color: const Color(0xFFEF4444),
            size: size * 0.6,
          ),
        ),
      );
    }

    // Standard unrevealed 3D tactile tile
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: const Color(0xFF475569),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}
