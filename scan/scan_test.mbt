///|
/// Roughly what a phone sees indoors, in the order U R F D L B.
let camera : Array[(Int32, Int32, Int32)] = [
  (196, 200, 205),
  (165, 38, 42),
  (44, 132, 84),
  (201, 196, 74),
  (208, 98, 48),
  (34, 72, 148),
]

///|
/// Photos of a cube: every side has its own brightness, every sticker some
/// noise.
fn photo(
  cube : @mooncube.Cube,
  rand : @random.Rand,
  noise : Int32,
  dark : Double,
) -> Array[(Int32, Int32, Int32)] {
  let side = [ for _ in 0..<6 => 1.0 - rand.double() * dark ]
  let out = []
  for i, f in cube.stickers() {
    let (r, g, b) = camera[f.index()]
    fn seen(v : Int32) -> Int32 {
      (v.to_double() * side[i / 9]).to_int() +
      rand.int(limit=noise * 2 + 1) -
      noise
    }

    out.push((seen(r), seen(g), seen(b)))
  }
  out
}

///|
/// The simple way: every sticker gets the colour of the nearest centre.
fn nearest(colors : Array[(Int32, Int32, Int32)]) -> String {
  let sb = StringBuilder()
  for c in colors {
    let mut best = 0
    let mut away = 1000000
    for f in 0..<6 {
      let m = colors[f * 9 + 4]
      let (r, g, b) = (c.0 - m.0, c.1 - m.1, c.2 - m.2)
      let d = r * r + g * g + b * b
      if d < away {
        away = d
        best = f
      }
    }
    sb.write_char(@mooncube.Face::from_index(best).letter())
  }
  sb.to_string()
}

///|
test "clean photos" {
  let rand = @random.Rand::chacha8(seed=b"photo-photo-photo-photo-photo-ph")
  for _ in 0..<20 {
    let cube = @solver.random_cube(rand)
    let found = @scan.read(photo(cube, rand, 0, 0))
    assert_true(found.cube == cube)
    assert_true(found.confidence > 0.95)
  }
}

///|
test "bad light and noise" {
  let rand = @random.Rand::chacha8(seed=b"night-night-night-night-night-ni")
  let mut right = 0
  let mut simple = 0
  for _ in 0..<100 {
    let cube = @solver.random_cube(rand)
    let colors = photo(cube, rand, 16, 0.55)
    if @scan.read(colors).cube == cube {
      right += 1
    }
    if nearest(colors) == cube.to_facelets() {
      simple += 1
    }
  }
  // measured: 97 of 100, and 2 of 100 for the simple way
  assert_true(right >= 95)
  assert_true(simple < 20)
}

///|
test "a few stickers that cannot be read at all" {
  let rand = @random.Rand::chacha8(seed=b"glare-glare-glare-glare-glare-gl")
  let mut right = 0
  for _ in 0..<100 {
    let cube = @solver.random_cube(rand)
    let colors = photo(cube, rand, 8, 0.3)
    // glare: three stickers are white in the photo, centres excepted
    for _ in 0..<3 {
      let i = rand.int(limit=54)
      if i % 9 != 4 {
        colors[i] = (250, 250, 250)
      }
    }
    if @scan.read(colors).cube == cube {
      right += 1
    }
  }
  // measured: 98 of 100
  assert_true(right >= 95)
}

///|
test "wrong number of colours" {
  let text = try @scan.read([(1, 2, 3)]) catch {
    e => e.to_string()
  } noraise {
    _ => "fine"
  }
  inspect(text, content="expected 54 colours, got 1")
}
