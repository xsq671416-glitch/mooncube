///|
/// The six faces, in the usual facelet order: up, right, front, down, left, back.
#derive(Eq, Compare, Hash)
pub(all) enum Face {
  U
  R
  F
  D
  L
  B
}

///|
pub impl Show for Face with fn output(self, logger) {
  logger.write_char(self.letter())
}

///|
let all_faces : FixedArray[Face] = [U, R, F, D, L, B]

///|
/// The letter used for this face in notation and in facelet strings.
pub fn Face::letter(self : Face) -> Char {
  match self {
    U => 'U'
    R => 'R'
    F => 'F'
    D => 'D'
    L => 'L'
    B => 'B'
  }
}

///|
/// Position of the face in `U R F D L B`, from 0 to 5.
pub fn Face::index(self : Face) -> Int32 {
  match self {
    U => 0
    R => 1
    F => 2
    D => 3
    L => 4
    B => 5
  }
}

///|
/// The face with the given index. Aborts when the index is not in `0..<6`.
pub fn Face::from_index(index : Int32) -> Face {
  all_faces[index]
}

///|
/// The face on the other side of the cube.
pub fn Face::opposite(self : Face) -> Face {
  all_faces[(self.index() + 3) % 6]
}

///|
/// One turn of one face. `turns` counts clockwise quarter turns: 1, 2 or 3,
/// so `{ face: R, turns: 3 }` is `R'`.
#derive(Eq, Compare, Hash)
pub struct Move {
  face : Face
  turns : Int32
}

///|
/// Makes a move from any number of quarter turns; `None` if nothing is left
/// after whole turns are taken away.
pub fn Move::new(face : Face, turns : Int32) -> Move? {
  let t = (turns % 4 + 4) % 4
  if t == 0 {
    None
  } else {
    Some({ face, turns: t, })
  }
}

///|
/// The 18 moves are numbered `face * 3 + turns - 1`.
pub fn Move::index(self : Move) -> Int32 {
  self.face.index() * 3 + self.turns - 1
}

///|
/// The inverse of `Move::index`. Aborts when the index is not in `0..<18`.
pub fn Move::from_index(index : Int32) -> Move {
  { face: Face::from_index(index / 3), turns: index % 3 + 1, }
}

///|
/// The move that undoes this one.
pub fn Move::inverse(self : Move) -> Move {
  { face: self.face, turns: 4 - self.turns, }
}

///|
pub impl Show for Move with fn output(self, logger) {
  logger.write_char(self.face.letter())
  match self.turns {
    2 => logger.write_char('2')
    3 => logger.write_char('\'')
    _ => ()
  }
}
