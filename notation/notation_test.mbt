///|
fn message(text : String) -> String {
  try @notation.parse(text) catch {
    e => e.to_string()
  } noraise {
    _ => "fine"
  }
}

///|
fn cube(text : String) -> @mooncube.Cube raise {
  @notation.parse(text).apply(@mooncube.Cube::solved())
}

///|
test "what is written comes back" {
  for
    text in [
      "R U R' U'", "Rw2 U' M E' S2 x y' z2", "(R U R' U')6", "[R, U]", "[R U R', D]2",
      "[F: [R, U]]'", "",
    ] {
    assert_eq(@notation.parse(text).to_string(), text)
  }
  // other spellings of the same thing
  inspect(@notation.parse("r u2 R’  // comment\n F"), content="Rw Uw2 R' F")
}

///|
test "mistakes are pointed at" {
  inspect(
    message("R U Q"),
    content="character 5: 'Q' is not cube notation",
  )
  inspect(
    message("(R U"),
    content="character 1: this bracket is never closed",
  )
  inspect(
    message("F [R U]"),
    content="character 3: write [A, B] or [A: B] inside square brackets",
  )
  inspect(
    message("R ) U"),
    content="character 3: ')' is not cube notation",
  )
}

///|
test "brackets mean what cubers mean" {
  assert_true(cube("[R, U]") == cube("R U R' U'"))
  assert_true(cube("[F: [R, U]]") == cube("F R U R' U' F'"))
  assert_true(cube("(R U)3'") == cube("U' R' U' R' U' R'"))
  assert_true(cube("(R U R' U')6").is_solved())
}

///|
test "wide turns, middle layers and rotations" {
  // each pair of texts is the same thing said in two ways
  for
    pair in [
      ("Rw", "L x"),
      ("Lw", "R x'"),
      ("Uw", "D y"),
      ("Dw", "U y'"),
      ("Fw", "B z"),
      ("Bw", "F z'"),
      ("M", "R L' x'"),
      ("E", "U D' y'"),
      ("S", "F' B z"),
      ("Rw", "R M'"),
      ("Uw", "U E'"),
      ("Fw", "F S"),
      ("x y x'", "z"),
      ("y R y'", "B"),
      ("x U x'", "F"),
      ("z U z'", "L"),
    ] {
    let (a, b) = pair
    let (ma, ha) = @notation.to_moves(@notation.parse(a).expand())
    let (mb, hb) = @notation.to_moves(@notation.parse(b).expand())
    let solved = @mooncube.Cube::solved()
    assert_true(solved.apply(ma) == solved.apply(mb))
    assert_true(ha == hb)
  }
  assert_true(cube("(M2 U2)4").is_solved())
  assert_true(cube("(M' U M U)4 (U' M' U' M)4").is_solved())
}

///|
test "inverse and mirror" {
  for text in ["R U' [F: M2, Rw]' (x D)3 S'", "[R, U]2 y Lw' E"] {
    let a = @notation.parse(
      text.replace(old="[F: M2, Rw]'", new="[F: [M2, Rw]]'"),
    )
    let both = a + a.inverse()
    assert_true(both.apply(@mooncube.Cube::solved()).is_solved())
    assert_true(@notation.to_moves(both.expand()).1.is_home())
    // the mirrored algorithm makes the mirrored cube
    let glass = @mooncube.Symmetry::new(up=U, right=L, front=F).unwrap()
    let (moves, hold) = @notation.to_moves(a.expand())
    let (mirrored, hold2) = @notation.to_moves(a.mirror().expand())
    let solved = @mooncube.Cube::solved()
    assert_true(solved.apply(moves).under(glass) == solved.apply(mirrored))
    for i in 0..<6 {
      let f = @mooncube.Face::from_index(i)
      assert_true(hold2.centre(glass.face(f)) == glass.face(hold.centre(f)))
    }
  }
}

///|
test "simplify" {
  inspect(@notation.parse("R R U U' F2 F2 R").simplify(), content="R'")
  inspect(@notation.parse("U D U' D").simplify(), content="D2")
  inspect(@notation.parse("(R U R')2").simplify(), content="R U2 R'")
  inspect(@notation.parse("R L R' M x x'").simplify(), content="L M")
}

///|
test "four ways to count" {
  let a = @notation.parse("R2 M U' x E2")
  inspect(a.length(), content="6")
  inspect(a.length(metric=Quarter), content="9")
  inspect(a.length(metric=Slice), content="4")
  inspect(a.length(metric=Execution), content="5")
}
