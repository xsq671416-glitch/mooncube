///|
let solver : @solver.Solver = @solver.Solver::new()

///|
fn cube(text : String) -> @mooncube.Cube raise {
  @notation.parse(text).apply(@mooncube.Cube::solved())
}

///|
test "short cubes get short answers" {
  inspect(solver.solve(@mooncube.Cube::solved()).length(), content="0")
  for text in ["R", "U2", "R U", "F' L2 D", "R U R' U'", "B2 R' D F2 L U'"] {
    let c = cube(text)
    let n = @notation.parse(text).length()
    let moves = solver.solve(c, goal=n)
    assert_true(moves.length() <= n)
    assert_true(c.apply(moves).is_solved())
  }
}

///|
test "superflip" {
  // every edge flipped in place: one of the cubes that need 20 moves
  let c = cube("U R2 F B R B2 R U2 L B2 R U' D' R2 F R' L B2 U2 F2")
  for i in 0..<12 {
    assert_eq(c.edge_at(i), i)
    assert_eq(c.edge_flip(i), 1)
  }
  let moves = solver.solve(c, goal=22)
  assert_true(c.apply(moves).is_solved())
  assert_true(moves.length() <= 22)
}

///|
test "random cubes" {
  let rand = @random.Rand::chacha8(seed=b"mooncube-mooncube-mooncube-moon!")
  let mut longest = 0
  for _ in 0..<60 {
    let c = @solver.random_cube(rand)
    let moves = solver.solve(c, goal=22)
    assert_true(c.apply(moves).is_solved())
    longest = @cmp.maximum(longest, moves.length())
  }
  assert_true(longest <= 22)
}

///|
test "scrambles" {
  let rand = @random.Rand::chacha8(seed=b"scramble-scramble-scramble-12345")
  let a = solver.scramble(rand)
  let b = solver.scramble(rand)
  assert_true(a.length() > 10)
  assert_false(
    @mooncube.Cube::solved().apply(a) == @mooncube.Cube::solved().apply(b),
  )
  let again = @random.Rand::chacha8(seed=b"scramble-scramble-scramble-12345")
  assert_true(solver.scramble(again) == a)
}
