///|
/// One plain turn: a grip and 1, 2 or 3 clockwise quarter turns. Middle
/// layers follow the face they are named with: M turns like L, E like D and
/// S like F; the cube rotations x, y and z turn like R, U and F.
#derive(Eq)
pub struct Turn {
  grip : Grip
  turns : Int32
}

///|
pub impl Show for Turn with fn output(self, logger) {
  Show::output(self.grip, logger)
  match self.turns {
    2 => logger.write_char('2')
    3 => logger.write_char('\'')
    _ => ()
  }
}

///|
/// Which axis the turn goes round: 0 for U and D, 1 for R and L, 2 for F and B.
fn Turn::axis(self : Turn) -> Int32 {
  match self.grip {
    Outer(f) | Wide(f) => f.index() % 3
    E | Y => 0
    M | X => 1
    S | Z => 2
  }
}

///|
/// How the colours of the centres have moved: `at[i]` is the face whose
/// centre is now on side `i`.
#derive(Eq)
struct Hold {
  at : FixedArray[@mooncube.Face]
}

///|
/// The cube held the normal way.
pub fn Hold::new() -> Hold {
  { at: FixedArray::makei(6, i => @mooncube.Face::from_index(i)), }
}

///|
/// The centre that is on side `face` at the moment.
pub fn Hold::centre(self : Hold, face : @mooncube.Face) -> @mooncube.Face {
  self.at[face.index()]
}

///|
/// True when the cube is held the way it started.
pub fn Hold::is_home(self : Hold) -> Bool {
  self == Hold::new()
}

///|
/// Four sides in the order in which one quarter turn sends each to the next,
/// for y, x and z.
let cycles : FixedArray[FixedArray[Int32]] = [
  [2, 4, 5, 1], // y: F -> L -> B -> R
  [2, 0, 5, 3], // x: F -> U -> B -> D
  [0, 1, 3, 4], // z: U -> R -> D -> L
]

///|
/// The change of names for somebody who calls the side in front of them F and
/// the side on top U, whatever centre is there. `cube.under(hold.symmetry())`
/// is the cube as that person sees it.
pub fn Hold::symmetry(self : Hold) -> @mooncube.Symmetry {
  fn side(centre : @mooncube.Face) -> @mooncube.Face {
    for i in 0..<6 {
      if self.at[i] == centre {
        return @mooncube.Face::from_index(i)
      }
    }
    abort("every centre is on some side")
  }

  @mooncube.Symmetry::new(up=side(U), right=side(R), front=side(F)).unwrap()
}

///|
fn Hold::rotate(self : Hold, axis : Int32, turns : Int32) -> Hold {
  let c = cycles[axis]
  let at = self.at.copy()
  for i in 0..<4 {
    at[c[(i + turns) % 4]] = self.at[c[i]]
  }
  { at, }
}

///|
/// Does one turn: gives the moves of the six faces that have the same effect,
/// as seen by somebody who never lets go of the centres, and how the cube is
/// held after it.
///
/// A wide turn or a middle layer is the same as turning the opposite faces and
/// then rotating the whole cube.
pub fn Hold::follow(self : Hold, turn : Turn) -> (Array[@mooncube.Move], Hold) {
  let n = turn.turns
  let axis = turn.axis()
  fn face(side : Int32, n : Int32) -> Array[@mooncube.Move] {
    match @mooncube.Move::new(self.at[side], n) {
      Some(m) => [m]
      None => []
    }
  }

  match turn.grip {
    Outer(f) => (face(f.index(), n), self)
    // Rw = L x, Lw = R x'
    Wide(f) => {
      let i = f.index()
      let rotated = self.rotate(axis, if i < 3 { n } else { 4 - n })
      (face((i + 3) % 6, n), rotated)
    }
    // M = R L' x', E = U D' y'
    M | E =>
      ([..face(axis, n), ..face(axis + 3, 4 - n)], self.rotate(axis, 4 - n))
    // S = F' B z
    S => ([..face(axis, 4 - n), ..face(axis + 3, n)], self.rotate(axis, n))
    X | Y | Z => ([], self.rotate(axis, n))
  }
}

///|
/// Rewrites a row of turns as moves of the six faces, and tells how the cube
/// is held at the end. See `Hold::follow`.
pub fn to_moves(turns : ArrayView[Turn]) -> (Array[@mooncube.Move], Hold) {
  let out = []
  let mut hold = Hold::new()
  for t in turns {
    let (moves, next) = hold.follow(t)
    out.append(moves)
    hold = next
  }
  (out, hold)
}

///|
/// Face moves only; see `to_moves`.
pub fn Alg::moves(self : Alg) -> Array[@mooncube.Move] {
  to_moves(self.expand()).0
}

///|
/// Does the algorithm on a cube. Pieces are compared with the centres, so a
/// plain rotation changes nothing.
pub fn Alg::apply(self : Alg, cube : @mooncube.Cube) -> @mooncube.Cube {
  cube.apply(self.moves())
}

///|
/// Ways to count the length of an algorithm.
pub(all) enum Metric {
  /// Any turn of a face counts 1, a middle layer 2. Used in competitions.
  Half
  /// Like `Half`, but a double turn counts 2.
  Quarter
  /// Middle layers count 1 as well.
  Slice
  /// Everything counts 1, even turning the whole cube over.
  Execution
}

///|
/// What one turn counts.
pub fn Turn::cost(self : Turn, metric~ : Metric = Half) -> Int32 {
  let quarters = if self.turns == 2 { 2 } else { 1 }
  match (self.grip, metric) {
    (X | Y | Z, Execution) => 1
    (X | Y | Z, _) => 0
    (M | E | S, Half) => 2
    (M | E | S, Quarter) => 2 * quarters
    (_, Quarter) => quarters
    _ => 1
  }
}

///|
/// Length of the algorithm. Turns are counted as written, so `R R` is 2.
pub fn Alg::length(self : Alg, metric~ : Metric = Half) -> Int32 {
  let mut sum = 0
  for t in self.expand() {
    sum += t.cost(metric~)
  }
  sum
}

///|
/// Merges turns that belong together: `R R` becomes `R2`, `U D U'` becomes
/// `D`, and what cancels out disappears. The cube and the way it is held end
/// up exactly the same.
pub fn Alg::simplify(self : Alg) -> Alg {
  let done : Array[Turn] = []
  for t in self.expand() {
    // turns round the same axis can change places, so look back through them
    let mut i = done.length() - 1
    while i >= 0 && done[i].axis() == t.axis() && done[i].grip != t.grip {
      i -= 1
    }
    if i >= 0 && done[i].axis() == t.axis() {
      let n = (done[i].turns + t.turns) % 4
      if n == 0 {
        done.remove(i) |> ignore
      } else {
        done[i] = { grip: t.grip, turns: n, }
      }
    } else {
      done.push(t)
    }
  }
  {
    nodes: [
      for t in done => Turn(t.grip, if t.turns == 3 { -1 } else { t.turns })
    ],
  }
}
