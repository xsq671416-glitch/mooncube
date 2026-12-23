// Pieces are numbered the way Kociemba numbers them.
// Corners: URF UFL ULB UBR DFR DLF DBL DRB
// Edges:   UR UF UL UB DR DF DL DB FR FL BL BR

///|
let corner_names : FixedArray[String] = [
  "URF", "UFL", "ULB", "UBR", "DFR", "DLF", "DBL", "DRB",
]

///|
let edge_names : FixedArray[String] = [
  "UR", "UF", "UL", "UB", "DR", "DF", "DL", "DB", "FR", "FL", "BL", "BR",
]

///|
/// A cube described by its pieces: which piece sits in each place, and how it
/// is twisted or flipped there. Values are never changed in place, so a cube
/// can be shared freely.
struct Cube {
  cp : FixedArray[Int32]
  co : FixedArray[Int32]
  ep : FixedArray[Int32]
  eo : FixedArray[Int32]
}

///|
/// The solved cube.
pub fn Cube::solved() -> Cube {
  {
    cp: FixedArray::makei(8, i => i),
    co: FixedArray::make(8, 0),
    ep: FixedArray::makei(12, i => i),
    eo: FixedArray::make(12, 0),
  }
}

///|
pub impl Eq for Cube with fn equal(self, other) {
  for i in 0..<8 {
    if self.cp[i] != other.cp[i] || self.co[i] != other.co[i] {
      return false
    }
  }
  for i in 0..<12 {
    if self.ep[i] != other.ep[i] || self.eo[i] != other.eo[i] {
      return false
    }
  }
  true
}

///|
/// Which corner (0..<8) sits in place `i`.
pub fn Cube::corner_at(self : Cube, i : Int32) -> Int32 {
  self.cp[i]
}

///|
/// Clockwise twist (0, 1 or 2) of the corner in place `i`.
pub fn Cube::corner_twist(self : Cube, i : Int32) -> Int32 {
  self.co[i]
}

///|
/// Which edge (0..<12) sits in place `i`.
pub fn Cube::edge_at(self : Cube, i : Int32) -> Int32 {
  self.ep[i]
}

///|
/// Flip (0 or 1) of the edge in place `i`.
pub fn Cube::edge_flip(self : Cube, i : Int32) -> Int32 {
  self.eo[i]
}

///|
/// Does `self` first, then the moves that lead to `other`.
pub fn Cube::then(self : Cube, other : Cube) -> Cube {
  {
    cp: FixedArray::makei(8, i => self.cp[other.cp[i]]),
    co: FixedArray::makei(8, i => (self.co[other.cp[i]] + other.co[i]) % 3),
    ep: FixedArray::makei(12, i => self.ep[other.ep[i]]),
    eo: FixedArray::makei(12, i => (self.eo[other.ep[i]] + other.eo[i]) % 2),
  }
}

///|
/// The cube that brings `self` back to solved: `c.then(c.inverse())` is solved.
pub fn Cube::inverse(self : Cube) -> Cube {
  let out = Cube::solved()
  for i in 0..<8 {
    out.cp[self.cp[i]] = i
    out.co[self.cp[i]] = (3 - self.co[i]) % 3
  }
  for i in 0..<12 {
    out.ep[self.ep[i]] = i
    out.eo[self.ep[i]] = self.eo[i]
  }
  out
}

///|
fn quarter(
  cp : FixedArray[Int32],
  co : FixedArray[Int32],
  ep : FixedArray[Int32],
  eo : FixedArray[Int32],
) -> Cube {
  { cp, co, ep, eo, }
}

///|
let quarters : FixedArray[Cube] = {
  let c0 : FixedArray[Int32] = [0, 0, 0, 0, 0, 0, 0, 0]
  let e0 : FixedArray[Int32] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  [
    // U
    quarter(
      [3, 0, 1, 2, 4, 5, 6, 7],
      c0,
      [3, 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11],
      e0,
    ),
    // R
    quarter(
      [4, 1, 2, 0, 7, 5, 6, 3],
      [2, 0, 0, 1, 1, 0, 0, 2],
      [8, 1, 2, 3, 11, 5, 6, 7, 4, 9, 10, 0],
      e0,
    ),
    // F
    quarter(
      [1, 5, 2, 3, 0, 4, 6, 7],
      [1, 2, 0, 0, 2, 1, 0, 0],
      [0, 9, 2, 3, 4, 8, 6, 7, 1, 5, 10, 11],
      [0, 1, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0],
    ),
    // D
    quarter(
      [0, 1, 2, 3, 5, 6, 7, 4],
      c0,
      [0, 1, 2, 3, 5, 6, 7, 4, 8, 9, 10, 11],
      e0,
    ),
    // L
    quarter(
      [0, 2, 6, 3, 4, 1, 5, 7],
      [0, 1, 2, 0, 0, 2, 1, 0],
      [0, 1, 10, 3, 4, 5, 9, 7, 8, 2, 6, 11],
      e0,
    ),
    // B
    quarter(
      [0, 1, 3, 7, 4, 5, 2, 6],
      [0, 0, 1, 2, 0, 0, 2, 1],
      [0, 1, 2, 11, 4, 5, 6, 10, 8, 9, 3, 7],
      [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 1],
    ),
  ]
}

///|
let move_cubes : FixedArray[Cube] = {
  let out = FixedArray::make(18, Cube::solved())
  for f in 0..<6 {
    let mut c = quarters[f]
    for t in 0..<3 {
      out[f * 3 + t] = c
      c = c.then(quarters[f])
    }
  }
  out
}

///|
/// The cube after one more move.
pub fn Cube::turn(self : Cube, m : Move) -> Cube {
  self.then(move_cubes[m.index()])
}

///|
/// The cube after a whole list of moves, from first to last.
pub fn Cube::apply(self : Cube, moves : ArrayView[Move]) -> Cube {
  let mut c = self
  for m in moves {
    c = c.turn(m)
  }
  c
}

///|
/// True when every piece is home and nothing is twisted or flipped.
pub fn Cube::is_solved(self : Cube) -> Bool {
  self == Cube::solved()
}

///|
fn parity(p : FixedArray[Int32]) -> Int32 {
  let mut n = 0
  for i in 0..<p.length() {
    for j in (i + 1)..<p.length() {
      if p[i] > p[j] {
        n += 1
      }
    }
  }
  n % 2
}

///|
fn check_perm(p : ArrayView[Int32], n : Int32) -> Int32? {
  if p.length() != n {
    return Some(-1)
  }
  let seen = FixedArray::make(n, false)
  for i, x in p {
    if x < 0 || x >= n || seen[x] {
      return Some(i)
    }
    seen[x] = true
  }
  None
}

///|
/// Builds a cube from piece numbers and checks that it can be reached by
/// turning faces. Orders are the same as in `corner_at` and `edge_at`.
pub fn Cube::from_pieces(
  corners~ : ArrayView[Int32],
  twists~ : ArrayView[Int32],
  edges~ : ArrayView[Int32],
  flips~ : ArrayView[Int32],
) -> Cube raise CubeError {
  if check_perm(corners, 8) is Some(i) {
    raise DuplicateCorner(place_name(corner_names, i))
  }
  if check_perm(edges, 12) is Some(i) {
    raise DuplicateEdge(place_name(edge_names, i))
  }
  if twists.length() != 8 || twists.any(x => x < 0 || x > 2) {
    raise TwistedCorner
  }
  if flips.length() != 12 || flips.any(x => x < 0 || x > 1) {
    raise FlippedEdge
  }
  let c : Cube = {
    cp: FixedArray::makei(8, i => corners[i]),
    co: FixedArray::makei(8, i => twists[i]),
    ep: FixedArray::makei(12, i => edges[i]),
    eo: FixedArray::makei(12, i => flips[i]),
  }
  c.check()
  c
}

///|
fn place_name(names : FixedArray[String], i : Int32) -> String {
  if i < 0 {
    "?"
  } else {
    names[i]
  }
}

///|
fn Cube::check(self : Cube) -> Unit raise CubeError {
  let mut twist = 0
  for x in self.co {
    twist += x
  }
  if twist % 3 != 0 {
    raise TwistedCorner
  }
  let mut flip = 0
  for x in self.eo {
    flip += x
  }
  if flip % 2 != 0 {
    raise FlippedEdge
  }
  if parity(self.cp) != parity(self.ep) {
    raise SwappedPieces
  }
}
