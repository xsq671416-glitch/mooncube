// The solid view shows U, F and R. Points of space (x to the right, y up, z
// towards you, as in `@mooncube.sticker_position`) are turned a little and
// then seen from far away, so parallel lines stay parallel.

///|
/// Position on the paper, in units of one cubie, with the middle of the cube
/// at (0, 0).
fn project(p : (Double, Double, Double)) -> (Double, Double) {
  let (x, y, z) = p
  // turned 38 degrees to the left, then tipped 27 degrees towards you
  let (sin_a, cos_a) = (0.6157, 0.7880)
  let (sin_b, cos_b) = (0.4540, 0.8910)
  let right = x * cos_a - z * sin_a
  let near = x * sin_a + z * cos_a
  (right, near * sin_b - y * cos_b)
}

///|
fn spot(index : Int32) -> (Double, Double, Double) {
  let (x, y, z) = @mooncube.sticker_position(index)
  // the surface is 1.5 cubies away from the middle
  fn flat(v : Int32) -> Double {
    if v.abs() == 2 {
      v.to_double() * 0.75
    } else {
      v.to_double()
    }
  }

  (flat(x), flat(y), flat(z))
}

///|
fn between(
  a : (Double, Double, Double),
  b : (Double, Double, Double),
  t : Double,
) -> (Double, Double, Double) {
  (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t)
}

///|
/// Draws a cube into a bigger picture; the middle of the cube is at (cx, cy).
fn write_solid(
  sb : StringBuilder,
  cube : @mooncube.Cube,
  cx : Double,
  cy : Double,
  unit : Double,
  palette : Palette,
  shown : (Int32) -> Bool,
) -> Unit {
  let colors = cube.stickers()
  fn point(p : (Double, Double, Double)) -> String {
    let (x, y) = project(p)
    "\{fmt(cx + x * unit)},\{fmt(cy + y * unit)}"
  }

  for f in [0, 2, 1] {
    let o = f * 9
    // the four corners of the face, a little beyond its corner stickers
    let (a, b, c, d) = (spot(o), spot(o + 2), spot(o + 8), spot(o + 6))
    let outline = [
        between(c, a, 1.25),
        between(d, b, 1.25),
        between(a, c, 1.25),
        between(b, d, 1.25),
      ]
      .map(point)
      .join(" ")
    sb.write_string(
      "<polygon points=\"\{outline}\" fill=\"\{palette.body}\" stroke=\"\{palette.body}\" stroke-width=\"\{fmt(unit * 0.08)}\" stroke-linejoin=\"round\"/>",
    )
    // half a cubie along a row and along a column
    let row = between((0, 0, 0), sub(b, a), 0.25)
    let column = between((0, 0, 0), sub(d, a), 0.25)
    for i in 0..<9 {
      let m = spot(o + i)
      let k = 0.78
      fn corner(s : Double, t : Double) -> String {
        point(
          (
            m.0 + (row.0 * s + column.0 * t) * k,
            m.1 + (row.1 * s + column.1 * t) * k,
            m.2 + (row.2 * s + column.2 * t) * k,
          ),
        )
      }

      let color = if shown(o + i) {
        palette.color(colors[o + i])
      } else {
        palette.grey
      }
      sb.write_string(
        "<polygon points=\"\{corner(-1, -1)} \{corner(1, -1)} \{corner(1, 1)} \{corner(-1, 1)}\" fill=\"\{color}\" stroke=\"\{color}\" stroke-width=\"\{fmt(unit * 0.12)}\" stroke-linejoin=\"round\"/>",
      )
    }
  }
}

///|
fn sub(
  a : (Double, Double, Double),
  b : (Double, Double, Double),
) -> (Double, Double, Double) {
  (a.0 - b.0, a.1 - b.1, a.2 - b.2)
}

///|
/// Where to draw the arrows for a turn: for each layer that moves, the numbers
/// of the first and the last sticker along the arrow. Turns round the front
/// axis are shown on top, all others in front.
pub fn arrows(turn : @notation.Turn) -> Array[(Int32, Int32)] {
  // front face: 18 19 20 / 21 22 23 / 24 25 26, top face: ... / 6 7 8
  let left = [(20, 18), (23, 21), (26, 24)]
  let up = [(26, 20), (25, 19), (24, 18)]
  let right = [(6, 8), (3, 5), (0, 2)]
  fn back(a : Array[(Int32, Int32)]) -> Array[(Int32, Int32)] {
    a.map(r => (r.1, r.0))
  }

  let list = match turn.grip {
    Outer(U) => [left[0]]
    Wide(U) => [left[0], left[1]]
    E => back([left[1]])
    Outer(D) => back([left[2]])
    Wide(D) => back([left[1], left[2]])
    Y => left
    Outer(R) => [up[0]]
    Wide(R) => [up[0], up[1]]
    M => back([up[1]])
    Outer(L) => back([up[2]])
    Wide(L) => back([up[1], up[2]])
    X => up
    Outer(F) => [right[0]]
    Wide(F) => [right[0], right[1]]
    S => [right[1]]
    Outer(B) => back([right[2]])
    Wide(B) => back([right[1], right[2]])
    Z => right
  }
  if turn.turns == 3 {
    back(list)
  } else {
    list
  }
}

///|
/// Arrows that show a turn on the solid view. A half turn has two heads.
fn write_arrows(
  sb : StringBuilder,
  turn : @notation.Turn,
  cx : Double,
  cy : Double,
  unit : Double,
) -> Unit {
  for r in arrows(turn) {
    let (ax, ay) = project(between(spot(r.0), spot(r.1), -0.05))
    let (bx, by) = project(between(spot(r.0), spot(r.1), 1.12))
    let (ax, ay) = (cx + ax * unit, cy + ay * unit)
    let (bx, by) = (cx + bx * unit, cy + by * unit)
    let len = ((bx - ax) * (bx - ax) + (by - ay) * (by - ay)).sqrt()
    let (dx, dy) = ((bx - ax) / len * unit, (by - ay) / len * unit)
    let sketch = StringBuilder()
    sketch.write_string(
      "M\{fmt(ax)} \{fmt(ay)}L\{fmt(bx - dx * 0.1)} \{fmt(by - dy * 0.1)}",
    )
    let heads = if turn.turns == 2 { 2 } else { 1 }
    for h in 0..<heads {
      let (x, y) = (
        bx - dx * 0.42 * h.to_double(),
        by - dy * 0.42 * h.to_double(),
      )
      let (px, py) = (x - dx * 0.4, y - dy * 0.4)
      sketch.write_string(
        "M\{fmt(px - dy * 0.32)} \{fmt(py + dx * 0.32)}L\{fmt(x)} \{fmt(y)}L\{fmt(px + dy * 0.32)} \{fmt(py - dx * 0.32)}",
      )
    }
    let d = sketch.to_string()
    for pen in [("#ffffff", 0.34), ("#111318", 0.17)] {
      let (color, width) = pen
      sb.write_string(
        "<path d=\"\{d}\" fill=\"none\" stroke=\"\{color}\" stroke-width=\"\{fmt(width * unit)}\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>",
      )
    }
  }
}

///|
/// A picture of the cube seen from the front, a bit from above and from the
/// right, as SVG. `size` is the width of one cubie.
///
/// With `turn`, arrows show what to turn next. `shown` picks the stickers that
/// get their colour; the others are grey, which helps to point something out.
/// `hold` is the way the cube is held, if it has been turned over.
pub fn solid(
  cube : @mooncube.Cube,
  size~ : Double = 40,
  palette~ : Palette = Palette::new(),
  turn? : @notation.Turn,
  shown~ : (Int32) -> Bool = _ => true,
  hold~ : @notation.Hold = @notation.Hold::new(),
) -> String {
  let sb = StringBuilder()
  let (w, h) = (size * 4.6, size * 4.9)
  write_solid(
    sb,
    cube.under(hold.symmetry()),
    w / 2,
    h / 2,
    size,
    palette.under(hold),
    shown,
  )
  if turn is Some(t) {
    write_arrows(sb, t, w / 2, h / 2, size)
  }
  svg(w, h, cube.to_facelets(), sb.to_string())
}

///|
/// A sheet of pictures, one for each turn, like the leaflet in the box: every
/// picture shows the cube before the turn, with an arrow for the turn and its
/// name below. The last picture is the result. `hold` is the way the cube is
/// held before the first turn.
pub fn sheet(
  cube : @mooncube.Cube,
  alg : @notation.Alg,
  columns~ : Int32 = 6,
  size~ : Double = 26,
  palette~ : Palette = Palette::new(),
  hold~ : @notation.Hold = @notation.Hold::new(),
) -> String {
  let turns = alg.expand()
  let count = turns.length() + 1
  let columns = @cmp.maximum(1, @cmp.minimum(columns, count))
  let (w, h) = (size * 4.9, size * 6.2)
  let sb = StringBuilder()
  let mut hold = hold
  let mut now = cube
  for i in 0..<count {
    let cx = ((i % columns).to_double() + 0.5) * w
    let top = (i / columns).to_double() * h
    let cy = top + size * 2.45
    write_solid(
      sb,
      now.under(hold.symmetry()),
      cx,
      cy,
      size,
      palette.under(hold),
      _ => true,
    )
    let label = if i < turns.length() {
      write_arrows(sb, turns[i], cx, cy, size)
      let (moves, next) = hold.follow(turns[i])
      now = now.apply(moves)
      hold = next
      "\{i + 1}. \{turns[i]}"
    } else {
      "✓"
    }
    sb.write_string(
      "<text x=\"\{fmt(cx)}\" y=\"\{fmt(top + size * 5.6)}\" text-anchor=\"middle\" font-family=\"system-ui, sans-serif\" font-size=\"\{fmt(size * 0.62)}\" fill=\"#33363d\">\{label}</text>",
    )
  }
  let rows = (count + columns - 1) / columns
  svg(
    w * columns.to_double(),
    h * rows.to_double(),
    alg.to_string(),
    sb.to_string(),
  )
}

///|
/// The colours for a cube that is held another way.
fn Palette::under(self : Palette, hold : @notation.Hold) -> Palette {
  fn pick(from : FixedArray[String]) -> FixedArray[String] {
    FixedArray::makei(6, i => {
      from[hold.centre(@mooncube.Face::from_index(i)).index()]
    })
  }

  {
    ..self,
    colors: pick(self.colors),
    english: pick(self.english),
    chinese: pick(self.chinese),
  }
}
