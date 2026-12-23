///|
fn seq(text : String) -> Array[@mooncube.Move] {
  let out = []
  for part in text.split(" ") {
    let s = part.to_owned()
    if s is "" {
      continue
    }
    let face : @mooncube.Face = match s.unsafe_get(0) {
      'U' => U
      'R' => R
      'F' => F
      'D' => D
      'L' => L
      _ => B
    }
    let turns = if s.has_suffix("2") {
      2
    } else if s.has_suffix("'") {
      3
    } else {
      1
    }
    out.push(@mooncube.Move::new(face, turns).unwrap())
  }
  out
}

///|
fn order(text : String) -> Int32 {
  let m = seq(text)
  let mut c = @mooncube.Cube::solved().apply(m)
  let mut n = 1
  while !c.is_solved() {
    c = c.apply(m)
    n += 1
  }
  n
}

///|
test "every face turned four times is back to solved" {
  for i in 0..<6 {
    let f = @mooncube.Face::from_index(i)
    assert_eq(order(f.to_string()), 4)
    assert_eq(order(f.to_string() + "2"), 2)
  }
}

///|
test "known orders of short sequences" {
  inspect(order("R U R' U'"), content="6")
  inspect(order("R U"), content="105")
  inspect(order("R U2 D' B D'"), content="1260")
  inspect(order("R2 U2"), content="6")
  inspect(order("F R U R' U' F'"), content="6")
}

///|
test "facelets of one turn" {
  let c = @mooncube.Cube::solved().apply(seq("R"))
  inspect(
    c.to_facelets(),
    content="UUFUUFUUFRRRRRRRRRFFDFFDFFDDDBDDBDDBLLLLLLLLLUBBUBBUBB",
  )
}

///|
test "facelets round trip" {
  let c = @mooncube.Cube::solved().apply(
    seq("D2 F' R2 U L B2 D R' F U2 L2 B R U' F2 D L' B' U R"),
  )
  let back = @mooncube.Cube::from_facelets(c.to_facelets())
  assert_true(back == c)
  assert_false(c.is_solved())
}

///|
test "inverse" {
  let c = @mooncube.Cube::solved().apply(seq("R U F' L2 D B"))
  assert_true(c.then(c.inverse()).is_solved())
  assert_true(c.inverse().then(c).is_solved())
}

///|
test "a cube held another way is read by its centres" {
  // every letter shifted one face along: still a solved cube
  let c = @mooncube.Cube::from_facelets(
    "FFFFFFFFF RRRRRRRRR DDDDDDDDD BBBBBBBBB LLLLLLLLL UUUUUUUUU",
  )
  assert_true(c.is_solved())
}

///|
fn why(text : String) -> String {
  try @mooncube.Cube::from_facelets(text) catch {
    e => e.to_string()
  } noraise {
    _ => "fine"
  }
}

///|
test "scan mistakes are named" {
  let ok = "UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"
  inspect(why(ok), content="fine")
  inspect(why("UUU"), content="expected 54 stickers, got 3")
  inspect(
    why(ok.replace(old="R", new="X")),
    content="sticker 10: 'X' is not one of U R F D L B",
  )
  // sticker U9 read as R
  inspect(
    why("UUUUUUUURRRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"),
    content="colour U appears 8 times instead of 9",
  )
  // U9 and R2 swapped
  inspect(
    why("UUUUUUUURRURRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"),
    content="the three colours at corner URF cannot meet on a cube",
  )
  // corner URF twisted by hand
  inspect(
    why("UUUUUUUUFURRRRRRRRFFRFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"),
    content="a corner is twisted in place",
  )
  // edge UR flipped by hand
  inspect(
    why("UUUUURUUURURRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"),
    content="an edge is flipped in place",
  )
  // edges UR and UF swapped
  inspect(
    why("UUUUUUUUURFRRRRRRRFRFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB"),
    content="two pieces are swapped",
  )
}
