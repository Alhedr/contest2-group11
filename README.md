# Bomb Defusal v2 (Contest 2)

## Team
- Yosef Alhedr (engine.asm: timer, screen, input, animations)
- Henry Case (logic.asm: bomb setup, rules, MANUAL.md)

## About
A console bomb defusal game in 32-bit MASM with the Irvine32 library.
Cut the correct wire, then enter the PIN before time runs out.
The rules are in MANUAL.md.

Contest 2 builds on our Contest 1 game:
https://github.com/Alhedr/contest1-group11

## New in Contest 2
- Wire names decay after each strike
- 4 to 6 wires per game, with a different rule set for each
- Explode and defuse animations

## How to build
1. Open the Irvine32 project template in Visual Studio.
2. Add engine.asm and logic.asm to the project; keep bomb.inc in the same folder.
3. Build and run (Debug, x86).

## Controls
- 1-6: cut a wire
- Type the PIN in hex, then Enter