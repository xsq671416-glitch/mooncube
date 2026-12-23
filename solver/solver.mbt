///|
/// Solves cubes with Kociemba's two-phase method.
///
/// Phase 1 turns the cube until all twists and flips are gone and the four
/// middle layer edges are in the middle layer. Phase 2 finishes it using only
/// turns that keep it that way. The first phase is tried again and again with
/// more moves, because a longer start often allows a much shorter end.
///
/// Making a `Solver` fills its tables, which takes a moment, so make one and
/// keep it.
struct Solver {
  tables : Tables
}

///|
pub fn Solver::new() -> Solver {
  { tables: Tables::new(), }
}

///|
/// The same cube looked at from another side, ready to be searched.
priv struct View {
  /// undoes the way of looking
  back : @mooncube.Symmetry
  /// this is the inverse of the cube, so the answer must be turned round
  inverted : Bool
  edges : FixedArray[Int32]
  twist : Int32
  flip : Int32
  slice : Int32
  corner : Int32
}

///|
fn View::new(
  cube : @mooncube.Cube,
  s : @mooncube.Symmetry,
  inverted : Bool,
) -> View {
  let c = (if inverted { cube.inverse() } else { cube }).under(s)
  let edges = FixedArray::makei(12, i => c.edge_at(i))
  {
    back: s.inverse(),
    inverted,
    edges,
    twist: twist_of(FixedArray::makei(8, i => c.corner_twist(i))),
    flip: flip_of(FixedArray::makei(12, i => c.edge_flip(i))),
    slice: slice_of(edges),
    corner: rank(FixedArray::makei(8, i => c.corner_at(i))),
  }
}

///|
priv struct Search {
  tables : Tables
  goal : Int32
  effort : Int32
  mut nodes : Int32
  /// length of the best answer so far
  mut best : Int32
  mut answer : Array[@mooncube.Move]
  mut view : View
  path : FixedArray[Int32]
  // scratch space for the edges at the start of phase 2
  edges : FixedArray[Int32]
  other : FixedArray[Int32]
  eight : FixedArray[Int32]
  four : FixedArray[Int32]
}

///|
/// The search can stop: the answer is short enough, or there is one and the
/// time is up.
fn Search::over(self : Search) -> Bool {
  self.best <= self.goal || (self.best < 99 && self.nodes >= self.effort)
}

///|
/// Turning the same face twice in a row is pointless, and of two opposite
/// faces only one order has to be tried.
fn pointless(face : Int32, last : Int32) -> Bool {
  face == last || face + 3 == last
}

///|
/// Looks for all ways to end phase 1 after exactly `togo` more moves.
fn Search::phase1(
  self : Search,
  twist : Int32,
  flip : Int32,
  slice : Int32,
  corner : Int32,
  depth : Int32,
  togo : Int32,
  last : Int32,
) -> Unit {
  let t = self.tables
  if togo == 0 {
    self.start_phase2(corner, depth, last)
    return
  }
  for face in 0..<6 {
    if pointless(face, last) {
      continue
    }
    for k in 0..<3 {
      let m = face * 3 + k
      let slice2 = t.slice[slice * 18 + m]
      let twist2 = t.twist[twist * 18 + m]
      let far = t.twist_slice[twist2 * n_slice + slice2].to_int()
      // the other turns of this face are at most one move nearer
      if far > togo {
        break
      }
      if far == togo {
        continue
      }
      let flip2 = t.flip[flip * 18 + m]
      let far = t.flip_slice[flip2 * n_slice + slice2].to_int()
      if far > togo {
        break
      }
      if far == togo {
        continue
      }
      self.nodes += 1
      self.path[depth] = m
      self.phase1(
        twist2,
        flip2,
        slice2,
        t.corner[corner * 18 + m],
        depth + 1,
        togo - 1,
        face,
      )
      if self.over() {
        return
      }
    }
  }
}

///|
fn Search::start_phase2(
  self : Search,
  corner : Int32,
  depth : Int32,
  last : Int32,
) -> Unit {
  let t = self.tables
  // a phase 2 longer than 10 moves takes too long to rule out
  let room = @cmp.minimum(self.best - 1 - depth, 10)
  if room < 0 || t.corner_four[corner * n_perm4].to_int() - 3 > room {
    return
  }
  let mut now = self.edges
  let mut next = self.other
  for i in 0..<12 {
    now[i] = self.view.edges[i]
  }
  for d in 0..<depth {
    let e = effects[self.path[d]].edges
    for i in 0..<12 {
      next[i] = now[e[i]]
    }
    let swap = now
    now = next
    next = swap
  }
  for i in 0..<8 {
    self.eight[i] = now[i]
  }
  for i in 0..<4 {
    self.four[i] = now[i + 8] - 8
  }
  let edge = rank(self.eight)
  let four = rank(self.four)
  let far = @cmp.maximum(
    t.corner_four[corner * n_perm4 + four].to_int(),
    t.edge_four[edge * n_perm4 + four].to_int(),
  )
  for togo in far..<=room {
    if self.phase2(corner, edge, four, depth, togo, last) {
      self.keep(depth + togo)
      return
    }
  }
}

///|
/// Tries to finish with exactly `togo` moves.
fn Search::phase2(
  self : Search,
  corner : Int32,
  edge : Int32,
  four : Int32,
  depth : Int32,
  togo : Int32,
  last : Int32,
) -> Bool {
  if togo == 0 {
    return corner == 0 && edge == 0 && four == 0
  }
  let t = self.tables
  for k in 0..<10 {
    let m = phase2_moves[k]
    let face = m / 3
    if pointless(face, last) {
      continue
    }
    let four2 = t.four[four * 10 + k]
    let corner2 = t.corner[corner * 18 + m]
    if t.corner_four[corner2 * n_perm4 + four2].to_int() >= togo {
      continue
    }
    let edge2 = t.edge[edge * 10 + k]
    if t.edge_four[edge2 * n_perm4 + four2].to_int() >= togo {
      continue
    }
    self.nodes += 1
    self.path[depth] = m
    if self.phase2(corner2, edge2, four2, depth + 1, togo - 1, face) {
      return true
    }
  }
  false
}

///|
/// Remembers the path as the best answer, seen from the original side.
fn Search::keep(self : Search, length : Int32) -> Unit {
  let moves = Array::makei(length, i => {
    self.view.back.turn(@mooncube.Move::from_index(self.path[i]))
  })
  if self.view.inverted {
    moves.rev_in_place()
    for i, m in moves {
      moves[i] = m.inverse()
    }
  }
  self.best = length
  self.answer = moves
}

///|
/// Moves that solve the cube.
///
/// The search ends as soon as it has an answer of at most `goal` moves. If
/// that does not happen, it gives the best answer found after looking at
/// about `effort` positions. Every cube gets an answer, and the same cube
/// always gets the same one. No cube needs more than 20 moves.
pub fn Solver::solve(
  self : Solver,
  cube : @mooncube.Cube,
  goal~ : Int32 = 20,
  effort~ : Int32 = 1000000,
) -> Array[@mooncube.Move] {
  if cube.is_solved() {
    return []
  }
  let views = []
  for i in 0..<3 {
    // roll the cube over its URF corner, so that each axis is up once
    let s = @mooncube.Symmetry::new(
      up=@mooncube.Face::from_index(i),
      right=@mooncube.Face::from_index((i + 1) % 3),
      front=@mooncube.Face::from_index((i + 2) % 3),
    ).unwrap()
    views.push(View::new(cube, s, false))
    views.push(View::new(cube, s, true))
  }
  let search : Search = {
    tables: self.tables,
    goal,
    effort,
    nodes: 0,
    best: 99,
    answer: [],
    view: views[0],
    path: FixedArray::make(64, 0),
    edges: FixedArray::make(12, 0),
    other: FixedArray::make(12, 0),
    eight: FixedArray::make(8, 0),
    four: FixedArray::make(4, 0),
  }
  for length = 0; !search.over() && length < search.best; length = length + 1 {
    for v in views {
      let t = self.tables
      let far = @cmp.maximum(
        t.twist_slice[v.twist * n_slice + v.slice].to_int(),
        t.flip_slice[v.flip * n_slice + v.slice].to_int(),
      )
      if far > length {
        continue
      }
      search.view = v
      search.phase1(v.twist, v.flip, v.slice, v.corner, 0, length, -9)
      if search.over() {
        break
      }
    }
  }
  search.answer
}
