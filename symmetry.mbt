///|
/// One of the 48 ways to put a cube back into its own outline: 24 rotations,
/// and the same 24 seen in a mirror.
///
/// A symmetry says where each face goes, so it can be applied to faces, moves
/// and whole cubes. It is used by the solver to look at a cube from several
/// sides, and by `Cube::canonical` to recognise the same position again.
struct Symmetry {
  /// face index -> face index
  faces : FixedArray[Int32]
  /// sticker index -> sticker index
  stickers : FixedArray[Int32]
  mirror : Bool
}

///|
/// Directions of the faces U R F D L B, with x to the right, y up, z to you.
let normals : FixedArray[(Int32, Int32, Int32)] = [
  (0, 1, 0),
  (1, 0, 0),
  (0, 0, 1),
  (0, -1, 0),
  (-1, 0, 0),
  (0, 0, -1),
]

///|
/// For each face: the direction of a row (left to right) and of a column
/// (top to bottom) when you look straight at it.
let right_down : FixedArray[((Int32, Int32, Int32), (Int32, Int32, Int32))] = [
  ((1, 0, 0), (0, 0, 1)),
  ((0, 0, -1), (0, -1, 0)),
  ((1, 0, 0), (0, -1, 0)),
  ((1, 0, 0), (0, 0, -1)),
  ((0, 0, 1), (0, -1, 0)),
  ((-1, 0, 0), (0, -1, 0)),
]

///|
/// Centre of a sticker. Cubies are one unit apart and the cube is centred on
/// the origin, so a sticker on the right face has x = 2.
pub fn sticker_position(index : Int32) -> (Int32, Int32, Int32) {
  let f = index / 9
  let row = index % 9 / 3 - 1
  let col = index % 3 - 1
  let (nx, ny, nz) = normals[f]
  let ((rx, ry, rz), (dx, dy, dz)) = right_down[f]
  (
    nx * 2 + rx * col + dx * row,
    ny * 2 + ry * col + dy * row,
    nz * 2 + rz * col + dz * row,
  )
}

///|
fn sticker_at(p : (Int32, Int32, Int32)) -> Int32 {
  for i in 0..<54 {
    if sticker_position(i) == p {
      return i
    }
  }
  abort("no sticker there")
}

///|
/// Builds the symmetry that sends the U, R and F faces to the given ones.
/// `None` when two of them are the same or opposite faces.
pub fn Symmetry::new(up~ : Face, right~ : Face, front~ : Face) -> Symmetry? {
  let a = [up.index(), right.index(), front.index()]
  if a[0] % 3 == a[1] % 3 || a[0] % 3 == a[2] % 3 || a[1] % 3 == a[2] % 3 {
    return None
  }
  let faces = FixedArray::makei(6, i => (a[i % 3] + i / 3 * 3) % 6)
  let (ux, uy, uz) = normals[a[0]]
  let (rx, ry, rz) = normals[a[1]]
  let (fx, fy, fz) = normals[a[2]]
  let stickers = FixedArray::makei(54, i => {
    let (x, y, z) = sticker_position(i)
    sticker_at(
      (
        x * rx + y * ux + z * fx,
        x * ry + y * uy + z * fy,
        x * rz + y * uz + z * fz,
      ),
    )
  })
  // right x up must point to the front, otherwise left and right are exchanged
  let det = (ry * uz - rz * uy) * fx +
    (rz * ux - rx * uz) * fy +
    (rx * uy - ry * ux) * fz
  Some({ faces, stickers, mirror: det < 0, })
}

///|
let symmetries : FixedArray[Symmetry] = {
  let turns = []
  let mirrors = []
  for u in all_faces {
    for r in all_faces {
      for f in all_faces {
        if Symmetry::new(up=u, right=r, front=f) is Some(s) {
          if s.mirror {
            mirrors.push(s)
          } else {
            turns.push(s)
          }
        }
      }
    }
  }
  FixedArray::from_array([..turns, ..mirrors])
}

///|
/// All 48 symmetries. The first 24 are rotations and the first one of all is
/// the one that changes nothing.
pub fn Symmetry::all() -> ArrayView[Symmetry] {
  symmetries[:]
}

///|
/// True for the 24 symmetries that need a mirror.
pub fn Symmetry::is_mirror(self : Symmetry) -> Bool {
  self.mirror
}

///|
/// Where this symmetry sends a face.
pub fn Symmetry::face(self : Symmetry, face : Face) -> Face {
  Face::from_index(self.faces[face.index()])
}

///|
/// The same move after the symmetry. In a mirror, clockwise becomes
/// anticlockwise.
pub fn Symmetry::turn(self : Symmetry, m : Move) -> Move {
  {
    face: self.face(m.face),
    turns: if self.mirror {
      4 - m.turns
    } else {
      m.turns
    },
  }
}

///|
/// The symmetry that undoes this one.
pub fn Symmetry::inverse(self : Symmetry) -> Symmetry {
  let faces = FixedArray::make(6, 0)
  for i, x in self.faces {
    faces[x] = i
  }
  let stickers = FixedArray::make(54, 0)
  for i, x in self.stickers {
    stickers[x] = i
  }
  { faces, stickers, mirror: self.mirror, }
}

///|
/// First `self`, then `other`.
pub fn Symmetry::then(self : Symmetry, other : Symmetry) -> Symmetry {
  {
    faces: self.faces.map(i => other.faces[i]),
    stickers: self.stickers.map(i => other.stickers[i]),
    mirror: self.mirror != other.mirror,
  }
}

///|
/// The cube you get when every move that made this one is replaced by its
/// image under `s`.
pub fn Cube::under(self : Cube, s : Symmetry) -> Cube {
  let old = self.stickers()
  let out = FixedArray::make(54, 0)
  for i in 0..<54 {
    out[s.stickers[i]] = s.faces[old[i].index()]
  }
  read_pieces(out) catch {
    _ => abort("a symmetry always gives a real cube")
  }
}

///|
/// One representative for up to 96 positions that differ only by the way the
/// cube is held, by a mirror, or by running the moves backwards. Two cubes
/// have the same canonical form exactly when they are related in this way.
pub fn Cube::canonical(self : Cube) -> Cube {
  let mut best = self
  let mut key = self.to_facelets()
  for c in [self, self.inverse()] {
    for s in symmetries {
      let d = c.under(s)
      let k = d.to_facelets()
      if k < key {
        best = d
        key = k
      }
    }
  }
  best
}
