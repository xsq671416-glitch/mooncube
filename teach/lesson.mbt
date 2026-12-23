///|
/// What the learner sees at the start of a lesson. The faces are those of the
/// cube as it is held after the setup turns.
#derive(Eq)
pub(all) enum Case {
  /// An edge of the cross can be brought home.
  CrossEdge
  /// The corner is above its place and the bottom colour looks to the right.
  CornerRight
  /// The same, but the bottom colour looks to the front.
  CornerFront
  /// The same, but the bottom colour looks up.
  CornerUp
  /// The corner is in the bottom layer but wrong, and has to come out first.
  CornerOut
  /// The edge has to go down to the right.
  EdgeRight
  /// The edge has to go down to the left.
  EdgeLeft
  /// The edge is in the middle layer but wrong, and has to come out first.
  EdgeOut
  /// No edge shows the top colour.
  Dot
  /// Two edges next to each other show it.
  Elbow
  /// Two edges opposite each other show it.
  Line
  /// No corner shows the top colour.
  NoCorner
  /// One corner shows it.
  OneCorner
  /// Two corners show it.
  TwoCorners
  /// Two corners on one side belong together.
  Pair
  /// No two corners belong together.
  NoPair
  /// Three edges change places and one is right.
  ThreeEdges
  /// No edge is right.
  FourEdges
  /// Only a turn of the top layer is missing.
  LastTurn
}

///|
/// One small step: turn the cube or the top layer as in `setup`, check that
/// it looks like `case`, then do `alg`.
///
/// Turns are written for somebody who follows along: after a `y` in one lesson
/// the cube stays the way it is held for the next one.
pub(all) struct Lesson {
  stage : Stage
  case : Case
  /// The piece that is being placed, named by the centres it belongs to.
  /// Empty when the lesson is about the whole top layer.
  piece : Array[@mooncube.Face]
  setup : @notation.Alg
  alg : @notation.Alg
}

///|
/// Setup and algorithm together.
pub fn Lesson::whole(self : Lesson) -> @notation.Alg {
  self.setup + self.alg
}

///|
fn alg(text : String) -> @notation.Alg {
  @notation.parse(text) catch {
    _ => abort("bad algorithm in the book")
  }
}

///|
/// `y`, `y2`, `y'` or nothing.
fn turn_cube(n : Int32) -> @notation.Alg {
  one(Y, n)
}

///|
fn turn_top(n : Int32) -> @notation.Alg {
  one(Outer(U), n)
}

///|
fn one(grip : @notation.Grip, n : Int32) -> @notation.Alg {
  match (n % 4 + 4) % 4 {
    0 => @notation.Alg::new([])
    3 => @notation.Alg::new([Turn(grip, -1)])
    k => @notation.Alg::new([Turn(grip, k)])
  }
}

///|
/// Faces touched by each place, bottom or top first.
let corner_faces : FixedArray[Array[@mooncube.Face]] = [
  [U, R, F],
  [U, F, L],
  [U, L, B],
  [U, B, R],
  [D, F, R],
  [D, L, F],
  [D, B, L],
  [D, R, B],
]

///|
let edge_faces : FixedArray[Array[@mooncube.Face]] = [
  [U, R],
  [U, F],
  [U, L],
  [U, B],
  [D, R],
  [D, F],
  [D, L],
  [D, B],
  [F, R],
  [F, L],
  [B, L],
  [B, R],
]

///|
fn cross_lesson(c : @mooncube.Cube) -> Lesson {
  let done = []
  let todo = []
  for i in 4..<8 {
    if edge_home(c, i) {
      done.push(i)
    } else {
      todo.push(i)
    }
  }
  // take the edge that needs the fewest moves without spoiling the others
  let mut piece = todo[0]
  let mut best = bring_home(c, [..done, piece])
  for p in todo[1:] {
    let moves = bring_home(c, [..done, p])
    if moves.length() < best.length() {
      best = moves
      piece = p
    }
  }
  {
    stage: Cross,
    case: CrossEdge,
    piece: edge_faces[piece],
    setup: alg(""),
    alg: @notation.Alg::from_moves(best),
  }
}

// Turning the top layer by U, or the whole cube by y, sends the piece in
// place i of a layer to place i + 1, counting UR UF UL UB, URF UFL ULB UBR
// and FR FL BL BR. So a piece goes from place i to place j with j - i turns.

///|
fn first_layer_lesson(c : @mooncube.Cube) -> Lesson {
  // corners in the top layer go straight home; take the easiest one
  let mut best = -1
  let mut cost = 99
  for i in 0..<4 {
    let slot = c.corner_at(i) - 4
    if slot >= 0 {
      let mut n = 0
      if slot != 0 {
        n += 1
      }
      if slot != i {
        n += 1
      }
      if c.corner_twist(i) == 0 {
        n += 2
      }
      if n < cost {
        best = i
        cost = n
      }
    }
  }
  if best >= 0 {
    let slot = c.corner_at(best) - 4
    let (case, text) = match c.corner_twist(best) {
      0 => (CornerUp, "R U2 R' U' R U R'")
      1 => (CornerRight, "R U R'")
      _ => (CornerFront, "F' U' F")
    }
    return {
      stage: FirstLayer,
      case,
      piece: corner_faces[slot + 4],
      setup: turn_cube(-slot) + turn_top(slot - best),
      alg: alg(text),
    }
  }
  for i in 4..<8 {
    if !corner_home(c, i) {
      return {
        stage: FirstLayer,
        case: CornerOut,
        piece: corner_faces[c.corner_at(i)],
        setup: turn_cube(4 - i),
        alg: alg("R U R'"),
      }
    }
  }
  abort("the first layer is finished")
}

///|
/// R F L B, the order in which `y` sends the sides round.
fn side_number(f : @mooncube.Face) -> Int32 {
  match f {
    R => 0
    F => 1
    L => 2
    _ => 3
  }
}

///|
fn second_layer_lesson(c : @mooncube.Cube) -> Lesson {
  let right = "U R U' R' U' F' U F"
  let left = "U' L' U L U F U' F'"
  for i in 0..<4 {
    let piece = c.edge_at(i)
    if piece >= 8 {
      let flip = c.edge_flip(i)
      let top = side_number(edge_faces[piece][flip])
      let side = side_number(edge_faces[piece][1 - flip])
      // the side sticker belongs in front, and the edge above it
      let n = 1 - side
      let to_right = (top + n + 4) % 4 == 0
      return {
        stage: SecondLayer,
        case: if to_right {
          EdgeRight
        } else {
          EdgeLeft
        },
        piece: edge_faces[piece],
        setup: turn_cube(n) + turn_top(1 - i - n),
        alg: alg(if to_right { right } else { left }),
      }
    }
  }
  for i in 8..<12 {
    if !edge_home(c, i) {
      return {
        stage: SecondLayer,
        case: EdgeOut,
        piece: edge_faces[c.edge_at(i)],
        setup: turn_cube(8 - i),
        alg: alg(right),
      }
    }
  }
  abort("the second layer is finished")
}

///|
fn top_lesson(
  stage : Stage,
  case : Case,
  turns : Int32,
  text : String,
) -> Lesson {
  { stage, case, piece: [], setup: turn_top(turns), alg: alg(text), }
}

///|
fn top_cross_lesson(c : @mooncube.Cube) -> Lesson {
  let up = [ for i in 0..<4 => c.edge_flip(i) == 0 ]
  for i in 0..<4 {
    if up[i] && up[(i + 1) % 4] {
      return top_lesson(TopCross, Elbow, 2 - i, "F U R U' R' F'")
    }
  }
  if up[0] || up[1] {
    let turns = if up[0] { 0 } else { 1 }
    top_lesson(TopCross, Line, turns, "F R U R' U' F'")
  } else {
    top_lesson(TopCross, Dot, 0, "F R U R' U' F'")
  }
}

///|
fn top_face_lesson(c : @mooncube.Cube) -> Lesson {
  let twists = [ for i in 0..<4 => c.corner_twist(i) ]
  let up = twists.filter(t => t == 0).length()
  // the twist that has to be at the front left before the turns begin
  let (case, wanted) = match up {
    0 => (NoCorner, 2)
    1 => (OneCorner, 0)
    _ => (TwoCorners, 1)
  }
  let i = twists.search(wanted).unwrap()
  top_lesson(TopFace, case, 1 - i, "R U R' U R U2 R'")
}

///|
fn top_corners_lesson(c : @mooncube.Cube) -> Lesson {
  let text = "R U R' U' R' F R2 U' R' U' R U R' F'"
  for i in 0..<4 {
    if c.corner_at((i + 1) % 4) == (c.corner_at(i) + 1) % 4 {
      return top_lesson(TopCorners, Pair, 1 - i, text)
    }
  }
  top_lesson(TopCorners, NoPair, 0, text)
}

///|
fn top_edges_lesson(c : @mooncube.Cube) -> Lesson {
  let turns = top_offset(c).unwrap()
  let right = [ for i in 0..<4 => c.edge_at(i) == (i + turns) % 4 ]
  if right.all(x => x) {
    return {
      stage: TopEdges,
      case: LastTurn,
      piece: [],
      setup: alg(""),
      alg: turn_top(turns),
    }
  }
  let one_way = "R U' R U R U R U' R' U' R2"
  let other_way = "R2 U R U R' U' R' U' R' U R'"
  match right.search(true) {
    None => top_lesson(TopEdges, FourEdges, 0, one_way)
    Some(i) => {
      let first = top_lesson(TopEdges, ThreeEdges, 3 - i, one_way)
      let after = first.whole().apply(c)
      let done = top_offset(after) is Some(d) &&
        all_of(0, 4, k => after.edge_at(k) == (k + d) % 4)
      if done {
        first
      } else {
        top_lesson(TopEdges, ThreeEdges, 3 - i, other_way)
      }
    }
  }
}

///|
/// What to do next with the cube the way it is held now, or `None` if it is
/// solved. The first layer is the one at the bottom.
pub fn next_lesson(cube : @mooncube.Cube) -> Lesson? {
  let stage = match Stage::of(cube) {
    Some(s) => s
    None => return None
  }
  Some(
    match stage {
      Cross => cross_lesson(cube)
      FirstLayer => first_layer_lesson(cube)
      SecondLayer => second_layer_lesson(cube)
      TopCross => top_cross_lesson(cube)
      TopFace => top_face_lesson(cube)
      TopCorners => top_corners_lesson(cube)
      TopEdges => top_edges_lesson(cube)
    },
  )
}

///|
/// The rotation that brings a face to the bottom.
fn turn_down(face : @mooncube.Face) -> @notation.Alg {
  match face {
    D => alg("")
    U => alg("z2")
    F => alg("x'")
    B => alg("x")
    R => alg("z")
    L => alg("z'")
  }
}

///|
/// All lessons from this cube to the solved one. `first` is the centre of the
/// layer to begin with; the first lesson then starts by turning that side to
/// the bottom.
pub fn lessons(
  cube : @mooncube.Cube,
  first~ : @mooncube.Face = D,
) -> Array[Lesson] {
  let begin = turn_down(first)
  let out = []
  let (_, hold) = @notation.to_moves(begin.expand())
  let mut view = cube.under(hold.symmetry())
  // from the names the learner uses now back to the real centres
  let mut real = hold.symmetry().inverse()
  while next_lesson(view) is Some(lesson) {
    let names = real
    let (moves, hold) = @notation.to_moves(lesson.whole().expand())
    view = view.apply(moves).under(hold.symmetry())
    real = hold.symmetry().inverse().then(real)
    out.push({
      ..lesson,
      piece: lesson.piece.map(f => names.face(f)),
      setup: if out.is_empty() {
        begin + lesson.setup
      } else {
        lesson.setup
      },
    })
  }
  out
}

///|
/// Every turn of a row of lessons, one after the other.
pub fn whole_solution(lessons : ArrayView[Lesson]) -> @notation.Alg {
  for lesson in lessons; sum = @notation.Alg::new([]) {
    continue sum + lesson.whole()
  } nobreak {
    sum
  }
}
