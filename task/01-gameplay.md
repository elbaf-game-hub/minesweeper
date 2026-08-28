# 01 — Gameplay

## Rules summary

Reveal safe cells, flag the mines.

> Full rules: https://en.wikipedia.org/wiki/Minesweeper

## Controls

Tap to reveal, long-press to flag. Tap revealed number = chord (reveal neighbors if flag count matches).

## Screen flow

1. Game (board + mine counter + timer + difficulty dropdown)
2. Win dialog (time, 'New game')
3. Lose dialog (mine revealed, 'New game')

## Difficulty

Beginner 9×9/10, Intermediate 16×16/40, Expert 16×30/99.

## Scoring

Best time per difficulty.

## State machine

The game moves through these states: **idle, playing, won, lost**.

```
      ┌──────────────┐
      │   playing    │
      └──┬───┬───┬───┘
         │   │   │
         │   │   └──► won
         │   └──────► lost
```
