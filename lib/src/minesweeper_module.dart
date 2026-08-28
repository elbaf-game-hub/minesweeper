part of '../minesweeper.dart';

GameModule get minesweeperModule => const _MinesweeperModule();

class _MinesweeperModule implements GameModule {
  const _MinesweeperModule();

  @override
  GameDescriptor get descriptor => const GameDescriptor(
        id: 'minesweeper',
        name: 'Minesweeper',
        description: 'Reveal safe cells, flag the mines.',
        icon: Icons.bomb_outlined,
        color: Color(0xFF787C7E),
        build: _buildPage,
      );

  static Widget _buildPage(BuildContext context) => const MinesweeperPage();
}
