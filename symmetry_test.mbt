///|
test "there are 24 rotations and 24 mirrors" {
  let all = @mooncube.Symmetry::all()
  inspect(all.length(), content="48")
  let mut mirrors = 0
  for s in all {
    if s.is_mirror() {
      mirrors += 1
    }
  }
  inspect(mirrors, content="24")
}

///|
test "a symmetry of a cube is the cube made by the changed moves" {
  let moves = seq("R U2 F' L D B' R2 U' L2 F D' B")
  let cube = @mooncube.Cube::solved().apply(moves)
  for s in @mooncube.Symmetry::all() {
    let other = @mooncube.Cube::solved().apply(moves.map(m => s.turn(m)))
    assert_true(cube.under(s) == other)
    assert_true(cube.under(s).under(s.inverse()) == cube)
  }
}

///|
test "canonical form ignores how the cube is held" {
  let moves = seq("R U R' U' F2 D")
  let cube = @mooncube.Cube::solved().apply(moves)
  let key = cube.canonical()
  for s in @mooncube.Symmetry::all() {
    assert_true(cube.under(s).canonical() == key)
  }
  assert_true(cube.inverse().canonical() == key)
  assert_false(cube.turn(moves[0]).canonical() == key)
}

///|
test "opposite or equal faces do not make a symmetry" {
  assert_true(@mooncube.Symmetry::new(up=U, right=D, front=F) is None)
  assert_true(@mooncube.Symmetry::new(up=U, right=R, front=R) is None)
}
