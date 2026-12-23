# mooncube

[![ci](https://github.com/xsq671416-glitch/mooncube/actions/workflows/ci.yml/badge.svg)](https://github.com/xsq671416-glitch/mooncube/actions/workflows/ci.yml)

[中文说明](README.zh.md)

Everything a Rubik's cube program needs, in plain MoonBit with no other
dependencies: read a cube from photo colours, check it, solve it in about 20
turns, explain a beginner's solution step by step, and draw the result.

![the solution of a scramble, one picture for each turn](docs/solution.svg)

| Package | What it does |
| --- | --- |
| `mooncube` | Cube state, moves, sticker strings with exact error messages, the 48 symmetries |
| `mooncube/notation` | Reads and writes cube notation: `Rw`, `M'`, `y2`, `(R U R' U')3`, `[R, U]`, `[F: [R, U]]` |
| `mooncube/solver` | Two-phase solver and random-position scrambles |
| `mooncube/teach` | Layer-by-layer lessons in English and Chinese, review of a finished solution |
| `mooncube/scan` | Finds the cube that best fits 54 measured colours, without calibration |
| `mooncube/draw` | SVG pictures (flat, solid, a sheet with arrows) and coloured terminal output |

It runs on every MoonBit backend. The tables of the solver are computed when it
starts, so there are no data files to ship.

## Install

```sh
moon add xsq671416-glitch/mooncube
```

Then list the packages you use in `moon.pkg`:

```
import {
  "xsq671416-glitch/mooncube",
  "xsq671416-glitch/mooncube/notation",
  "xsq671416-glitch/mooncube/solver",
}
```

## Solve

```mbt check
///|
test "solve a scramble" {
  let scramble = @notation.parse("R U2 F' L D B2 R' U F2 L' D2 B")
  let cube = scramble.apply(@mooncube.Cube::solved())
  // filling the tables takes a moment, so keep the solver
  let solver = @solver.Solver::new()
  let moves = solver.solve(cube)
  assert_true(moves.length() <= 20)
  assert_true(cube.apply(moves).is_solved())
}
```

`goal` and `effort` choose between a quick answer and a short one:

```mbt nocheck
solver.solve(cube, goal=22)                  // quick
solver.solve(cube, goal=18, effort=3000000)  // keeps looking for a while
```

## Check a cube that was typed in

Letters stand for the colour of a centre. Each face is read row by row, in the
order U R F D L B. The error says what is wrong and where:

```mbt check
///|
test "a corner was twisted by hand" {
  let text = "UUUUUUUUF URRRRRRRR FFRFFFFFF DDDDDDDDD LLLLLLLLL BBBBBBBBB"
  let message = try @mooncube.Cube::from_facelets(text) catch {
    e => e.to_string()
  } noraise {
    _ => "fine"
  }
  inspect(message, content="a corner is twisted in place")
}
```

## Read a cube from photos

Give `@scan.read` one colour for each sticker, for example the average of its
middle. Red and orange, or white and yellow, are hard to tell apart under a
lamp. So the stickers are not judged one by one. Among all cubes that can exist,
the one that fits the 54 colours best is chosen, and the light on each side is
worked out on the way.

```mbt check
///|
test "one side of the cube is in the shade" {
  let paint = [
    (196, 200, 205), // U white
    (165, 38, 42), // R red
    (44, 132, 84), // F green
    (201, 196, 74), // D yellow
    (208, 98, 48), // L orange
    (34, 72, 148), // B blue
  ]
  let cube = @notation.parse("F R U' B2 L").apply(@mooncube.Cube::solved())
  let colors = [
    for i, face in cube.stickers() => {
      let (r, g, b) = paint[face.index()]
      if i / 9 == 2 {
        (r / 2, g / 2, b / 2)
      } else {
        (r, g, b)
      }
    }
  ]
  let found = @scan.read(colors)
  assert_true(found.cube == cube)
  assert_true(found.confidence > 0.3)
}
```

In a test with 100 random cubes, noise and up to 55 % less light on some sides,
97 were read without a mistake. Taking the nearest centre colour for each
sticker gets 2 right.

## Teach

`@teach.lessons` solves the cube the way beginners learn it. Every lesson has a
stage, the turns to get ready, the turns to do, and an explanation:

```mbt check
///|
test "first lesson" {
  let cube = @notation.parse("R U' R'").apply(@mooncube.Cube::solved())
  let lesson = @teach.lessons(cube)[0]
  inspect(lesson.stage, content="first layer")
  inspect(lesson.alg, content="R U R'")
  let palette = @draw.Palette::new()
  inspect(
    lesson.explain(name=face => palette.english[face.index()]),
    content="The yellow-green-red corner is right above its place and yellow looks to the right. R lifts the empty place up, U pushes the corner into it, R' takes both down.",
  )
}
```

`@teach.next_lesson` gives only the next step, which is what an app needs that
follows a real cube. `@teach.review` goes the other way: it looks at somebody's
solution and tells when the cross, the first two layers and each step of the
last layer were finished.

## Draw

```mbt nocheck
@draw.net(cube)                 // the unfolded cube
@draw.solid(cube, turn~)        // seen from a corner, with an arrow for a turn
@draw.sheet(cube, alg)          // one picture for each turn
@draw.terminal(cube)            // for the console
```

All of them return text; the first three are complete SVG files.

## Command line

```sh
moon run cmd/mooncube -- solve "R U2 F' L D B2"
moon run cmd/mooncube -- teach --zh "R U2 F' L D B2"
moon run cmd/mooncube -- scramble -n 5
moon run cmd/mooncube -- draw --solution "R U2 F' L D B2" > solution.svg
moon run cmd/mooncube -- review "R U F" "F' U' R'"
moon run cmd/mooncube -- check UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB
```

A cube is given as 54 letters or as the turns that mix a solved one.

## How the solver works

It follows Herbert Kociemba's two-phase idea. Phase 1 removes all twists and
flips and brings the four middle edges into the middle layer. Phase 2 finishes
with turns that keep it that way. Four distance tables with about one million
entries each tell the search when it cannot succeed any more. The cube is
looked at from three sides, forwards and backwards, and all six searches take
turns, because one of them usually finds a short answer early.

| `goal` | cubes | average | longest | time for each |
| --- | --- | --- | --- | --- |
| 22 | 1000 | 20.05 turns | 22 | 28 ms |
| 20 (default) | 1000 | 19.77 turns | 21 | 68 ms |
| 19 | 200 | 19.47 turns | 21 | 284 ms |

Measured on random positions with the JavaScript backend (Node 22) on a small
cloud machine. Filling the tables takes about one second there, once. The
program behind these numbers is in `cmd/bench`.

## Limits

- Only the 3x3x3 cube.
- The solver does not prove that an answer is the shortest one.
- Turned centres, which matter on cubes with pictures, are ignored.
- `scan` starts from measured colours. Finding the stickers in a photo is left
  to the app.

## A page to play with

`web/` holds functions for JavaScript and a page with a turning 3D cube. Watch a
solution of about 20 turns, learn the layer-by-layer method with every turn told in
plain words, or solve the cube yourself: push a sticker and its layer follows the
finger. Afterwards the page shows how many turns each stage took, plays your solve
again, and compares it with the solution of the computer. Earlier solves are kept in
the browser.

```sh
moon build --target js --release
cp _build/js/release/build/web/web.js web/
python3 -m http.server -d web
```

## Development

```sh
moon check --target all
moon test
```

Most of the code and the tests were written by an AI assistant (Claude), under
the direction of the author. The checks above run on every change.

## License

Apache-2.0
