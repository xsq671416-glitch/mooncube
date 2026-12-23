///|
/// Where a single edge goes. An edge is described by one number, its place
/// times two plus its flip.
let edge_goes : FixedArray[FixedArray[Int32]] = FixedArray::makei(18, m => {
  let c = @mooncube.Cube::solved().turn(@mooncube.Move::from_index(m))
  let to = FixedArray::make(24, 0)
  for place in 0..<12 {
    // the edge now at `place` came from `edge_at(place)`
    for flip in 0..<2 {
      to[c.edge_at(place) * 2 + flip] = place * 2 +
        (flip + c.edge_flip(place)) % 2
    }
  }
  to
})

///|
fn find_edge(c : @mooncube.Cube, piece : Int32) -> Int32 {
  for i in 0..<12 {
    if c.edge_at(i) == piece {
      return i * 2 + c.edge_flip(i)
    }
  }
  abort("every edge is somewhere")
}

///|
/// The shortest way to bring all the given edges home, found by trying
/// everything one move deeper at a time. With all four edges of the cross
/// there are only 190 080 cases, so this is quick, and no cross needs more
/// than 8 moves.
fn bring_home(
  c : @mooncube.Cube,
  pieces : Array[Int32],
) -> Array[@mooncube.Move] {
  let size = pieces.fold(init=1, (n, _) => n * 24)
  let home = pieces.fold(init=0, (n, p) => n * 24 + p * 2)
  let start = pieces.fold(init=0, (n, p) => n * 24 + find_edge(c, p))
  // the move that led to a state, plus one; 0 for a state not seen yet
  let came = FixedArray::make(size, 0)
  let queue = [start]
  came[start] = 19
  for at = 0; came[home] == 0; at = at + 1 {
    let state = queue[at]
    for m in 0..<18 {
      let next = move_state(state, pieces.length(), m)
      if came[next] == 0 {
        came[next] = m + 1
        queue.push(next)
      }
    }
  }
  let out = []
  let mut state = home
  while came[state] != 19 {
    let m = @mooncube.Move::from_index(came[state] - 1)
    out.push(m)
    state = move_state(state, pieces.length(), m.inverse().index())
  }
  out.rev_in_place()
  out
}

///|
fn move_state(state : Int32, n : Int32, m : Int32) -> Int32 {
  let to = edge_goes[m]
  let mut rest = state
  let mut out = 0
  let mut unit = 1
  for _ in 0..<n {
    out += to[rest % 24] * unit
    rest = rest / 24
    unit *= 24
  }
  out
}

///|
/// The shortest cross on the bottom face, at most 8 moves.
pub fn best_cross(cube : @mooncube.Cube) -> Array[@mooncube.Move] {
  bring_home(cube, [4, 5, 6, 7])
}
