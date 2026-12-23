///|
/// A cube chosen so that every one of the 43 252 003 274 489 856 000 positions
/// is equally likely.
pub fn random_cube(rand : @random.Rand) -> @mooncube.Cube {
  let corners = shuffled(rand, 8)
  let edges = shuffled(rand, 12)
  if odd(corners) != odd(edges) {
    let x = edges[0]
    edges[0] = edges[1]
    edges[1] = x
  }
  let twists = [ for _ in 0..<7 => rand.int(limit=3) ]
  twists.push((3 - twists.fold(init=0, (a, b) => a + b) % 3) % 3)
  let flips = [ for _ in 0..<11 => rand.int(limit=2) ]
  flips.push(flips.fold(init=0, (a, b) => a + b) % 2)
  @mooncube.Cube::from_pieces(corners~, twists~, edges~, flips~) catch {
    _ => abort("made to be possible")
  }
}

///|
fn shuffled(rand : @random.Rand, n : Int32) -> Array[Int32] {
  let a = Array::makei(n, i => i)
  for i = n - 1; i > 0; i = i - 1 {
    let j = rand.int(limit=i + 1)
    let x = a[i]
    a[i] = a[j]
    a[j] = x
  }
  a
}

///|
fn odd(p : Array[Int32]) -> Bool {
  let mut n = 0
  for i in 0..<p.length() {
    for j in 0..<i {
      if p[j] > p[i] {
        n += 1
      }
    }
  }
  n % 2 == 1
}

///|
/// A scramble for practice: moves that lead to a random position, not just a
/// row of random moves. Positions that two moves would solve are skipped.
pub fn Solver::scramble(
  self : Solver,
  rand : @random.Rand,
) -> Array[@mooncube.Move] {
  for ;; {
    let moves = self.solve(random_cube(rand), goal=22, effort=20000)
    if moves.length() > 2 {
      moves.rev_in_place()
      for i, m in moves {
        moves[i] = m.inverse()
      }
      return moves
    }
  }
}
