///|
/// What can be wrong with a cube that was typed in or scanned by a camera.
/// Places are named after the faces they touch, such as `URF` or `BL`.
pub(all) suberror CubeError {
  /// A facelet string needs exactly 54 letters; this is how many there were.
  BadLength(Int32)
  /// The letter at this position is not one of `U R F D L B`.
  BadLetter(Int32, Char)
  /// Some colour does not appear nine times.
  BadCount(Face, Int32)
  /// Two centres have the same colour; the position of the second one.
  SameCentre(Int32)
  /// No real corner has the three colours seen in this place.
  NoSuchCorner(String)
  /// The corner in this place is also somewhere else.
  DuplicateCorner(String)
  /// No real edge has the two colours seen in this place.
  NoSuchEdge(String)
  /// The edge in this place is also somewhere else.
  DuplicateEdge(String)
  /// One corner was twisted by hand: turning faces cannot solve this cube.
  TwistedCorner
  /// One edge was flipped by hand.
  FlippedEdge
  /// Two pieces were swapped when the cube was put back together.
  SwappedPieces
}

///|
pub impl Show for CubeError with fn output(self, logger) {
  let s = match self {
    BadLength(n) => "expected 54 stickers, got \{n}"
    BadLetter(i, c) => "sticker \{i + 1}: '\{c}' is not one of U R F D L B"
    BadCount(f, n) => "colour \{f} appears \{n} times instead of 9"
    SameCentre(i) => "sticker \{i + 1}: two centres have the same colour"
    NoSuchCorner(p) => "the three colours at corner \{p} cannot meet on a cube"
    DuplicateCorner(p) => "the corner at \{p} appears twice"
    NoSuchEdge(p) => "the two colours at edge \{p} cannot meet on a cube"
    DuplicateEdge(p) => "the edge at \{p} appears twice"
    TwistedCorner => "a corner is twisted in place"
    FlippedEdge => "an edge is flipped in place"
    SwappedPieces => "two pieces are swapped"
  }
  logger.write_string(s)
}

///|
let corner_facelets : FixedArray[FixedArray[Int32]] = [
  [8, 9, 20],
  [6, 18, 38],
  [0, 36, 47],
  [2, 45, 11],
  [29, 26, 15],
  [27, 44, 24],
  [33, 53, 42],
  [35, 17, 51],
]

///|
let edge_facelets : FixedArray[FixedArray[Int32]] = [
  [5, 10],
  [7, 19],
  [3, 37],
  [1, 46],
  [32, 16],
  [28, 25],
  [30, 43],
  [34, 52],
  [23, 12],
  [21, 41],
  [50, 39],
  [48, 14],
]

///|
/// The face to which sticker `k` of a piece belongs when it is home.
fn home_face(facelets : FixedArray[Int32], k : Int32) -> Int32 {
  facelets[k] / 9
}

///|
/// The 54 stickers as face indices, in the order U1..U9 R1..R9 F1..F9 D1..D9
/// L1..L9 B1..B9. Each face is read row by row as you look at it.
pub fn Cube::stickers(self : Cube) -> FixedArray[Face] {
  let out = FixedArray::makei(54, i => Face::from_index(i / 9))
  for i in 0..<8 {
    for k in 0..<3 {
      out[corner_facelets[i][(k + self.co[i]) % 3]] = Face::from_index(
        home_face(corner_facelets[self.cp[i]], k),
      )
    }
  }
  for i in 0..<12 {
    for k in 0..<2 {
      out[edge_facelets[i][(k + self.eo[i]) % 2]] = Face::from_index(
        home_face(edge_facelets[self.ep[i]], k),
      )
    }
  }
  out
}

///|
/// The facelet string used by most cube programs, for example
/// `UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB` when solved.
pub fn Cube::to_facelets(self : Cube) -> String {
  let sb = StringBuilder()
  for f in self.stickers() {
    sb.write_char(f.letter())
  }
  sb.to_string()
}

///|
/// Same as `to_facelets`.
pub impl Show for Cube with fn output(self, logger) {
  logger.write_string(self.to_facelets())
}

///|
/// Reads a facelet string and checks everything that can go wrong with it.
/// Letters name colours by their centre, so any six different letters out of
/// `U R F D L B` work, whichever way the cube was held while scanning.
/// White space is ignored.
pub fn Cube::from_facelets(text : StringView) -> Cube raise CubeError {
  let seen : Array[Int32] = []
  for c in text {
    if c is (' ' | '\n' | '\r' | '\t') {
      continue
    }
    let i = match c {
      'U' => 0
      'R' => 1
      'F' => 2
      'D' => 3
      'L' => 4
      'B' => 5
      _ => raise BadLetter(seen.length(), c)
    }
    seen.push(i)
  }
  if seen.length() != 54 {
    raise BadLength(seen.length())
  }
  // colour -> face it stands for
  let face_of = FixedArray::make(6, -1)
  for f in 0..<6 {
    let c = seen[f * 9 + 4]
    if face_of[c] >= 0 {
      raise SameCentre(f * 9 + 4)
    }
    face_of[c] = f
  }
  let count = FixedArray::make(6, 0)
  let s = FixedArray::makei(54, i => face_of[seen[i]])
  for x in s {
    count[x] += 1
  }
  for f in 0..<6 {
    if count[f] != 9 {
      raise BadCount(Face::from_index(f), count[f])
    }
  }
  let out = read_pieces(s)
  out.check()
  out
}

///|
/// Finds the pieces from 54 face indices whose centres are already in order.
fn read_pieces(s : FixedArray[Int32]) -> Cube raise CubeError {
  let out = Cube::solved()
  let used = FixedArray::make(8, false)
  for i in 0..<8 {
    let at = corner_facelets[i]
    let mut ori = -1
    for k in 0..<3 {
      if s[at[k]] == 0 || s[at[k]] == 3 {
        ori = k
        break
      }
    }
    guard ori >= 0 else { raise NoSuchCorner(corner_names[i]) }
    let mut found = -1
    for j in 0..<8 {
      let ok = for k in 0..<3 {
        if s[at[(k + ori) % 3]] != home_face(corner_facelets[j], k) {
          break false
        }
      } nobreak {
        true
      }
      if ok {
        found = j
        break
      }
    }
    guard found >= 0 else { raise NoSuchCorner(corner_names[i]) }
    if used[found] {
      raise DuplicateCorner(corner_names[i])
    }
    used[found] = true
    out.cp[i] = found
    out.co[i] = ori
  }
  let used = FixedArray::make(12, false)
  for i in 0..<12 {
    let at = edge_facelets[i]
    let mut found = -1
    let mut flip = 0
    for j in 0..<12 {
      let a = home_face(edge_facelets[j], 0)
      let b = home_face(edge_facelets[j], 1)
      if s[at[0]] == a && s[at[1]] == b {
        found = j
        flip = 0
        break
      }
      if s[at[0]] == b && s[at[1]] == a {
        found = j
        flip = 1
        break
      }
    }
    guard found >= 0 else { raise NoSuchEdge(edge_names[i]) }
    if used[found] {
      raise DuplicateEdge(edge_names[i])
    }
    used[found] = true
    out.ep[i] = found
    out.eo[i] = flip
  }
  out
}
