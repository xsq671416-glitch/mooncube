// What a web page needs, as functions that take and return plain text, so that
// JavaScript can call them. Answers are JSON. A cube is always the string of
// its 54 stickers.

///|
/// The tables take a moment, so they are made when they are needed first.
let solver : Ref[@solver.Solver?] = Ref(None)

///|
fn get_solver() -> @solver.Solver {
  match solver.val {
    Some(s) => s
    None => {
      let s = @solver.Solver::new()
      solver.val = Some(s)
      s
    }
  }
}

///|
/// `{ "alg": "R U2 …", "cube": "…" }` for a random position.
#export_name("scramble")
pub fn scramble() -> String {
  let alg = @notation.Alg::from_moves(get_solver().scramble(@random.Rand()))
  let cube = alg.apply(@mooncube.Cube::solved())
  ({ "alg": alg.to_string(), "cube": cube.to_facelets() } : Json).stringify()
}

///|
/// A mistake, already in the language of the page.
priv suberror Problem {
  Problem(String)
}

///|
/// Runs `work` and turns a mistake into `{ "error": "…" }`.
fn answer(work : () -> Json raise) -> String {
  let json : Json = work() catch {
    Problem(text) => { "error": text }
    e => { "error": e.to_string() }
  }
  json.stringify()
}

///|
fn cube_of(text : String, chinese : Bool) -> @mooncube.Cube raise Problem {
  @mooncube.Cube::from_facelets(text) catch {
    e => raise Problem(problem(e, chinese))
  }
}

///|
fn problem(e : @mooncube.CubeError, chinese : Bool) -> String {
  if !chinese {
    return e.to_string()
  }
  let names = @draw.Palette::new().chinese
  match e {
    BadLength(n) => "要 54 个色块，现在有 \{n} 个"
    BadLetter(i, c) =>
      "第 \{i + 1} 个色块写的是 \{c}，只能是 U R F D L B"
    BadCount(f, n) => "\{names[f.index()]}色有 \{n} 块，应该是 9 块"
    SameCentre(_) => "有两个中心块颜色一样"
    NoSuchCorner(p) =>
      "\{p} 位置的角块，这三种颜色不可能碰在一起"
    DuplicateCorner(p) => "\{p} 位置的角块在别处已经有一个了"
    NoSuchEdge(p) =>
      "\{p} 位置的棱块，这两种颜色不可能碰在一起"
    DuplicateEdge(p) => "\{p} 位置的棱块在别处已经有一个了"
    TwistedCorner => "有一个角块被拧过，光靠转动还原不了"
    FlippedEdge => "有一条棱块被翻过，光靠转动还原不了"
    SwappedPieces => "有两块被装反了，光靠转动还原不了"
  }
}

///|
/// Does an algorithm on a cube: `{ "cube": "…" }`.
#export_name("follow")
pub fn follow(cube : String, alg : String, chinese : Bool) -> String {
  answer(() => {
    let cube = cube_of(cube, chinese)
    { "cube": @notation.parse(alg).apply(cube).to_facelets() }
  })
}

///|
/// `{ "solved": … }`, or the error if there is no such cube.
#export_name("check")
pub fn check(cube : String, chinese : Bool) -> String {
  answer(() => { "solved": cube_of(cube, chinese).is_solved() })
}

///|
/// A short solution: `{ "alg": "…", "turns": 19, "sheet": "<svg …>" }`.
#export_name("solve")
pub fn solve(cube : String, columns : Int32, chinese : Bool) -> String {
  answer(() => {
    let cube = cube_of(cube, chinese)
    let moves = get_solver().solve(cube)
    let alg = @notation.Alg::from_moves(moves)
    {
      "alg": alg.to_string(),
      "turns": moves.length(),
      "sheet": @draw.sheet(cube, alg, columns~),
    }
  })
}

///|
/// The lessons of the layer-by-layer method, each with its stage, its turns
/// and an explanation.
#export_name("teach")
pub fn teach(cube : String, chinese : Bool) -> String {
  answer(() => {
    let palette = @draw.Palette::new()
    let names = if chinese { palette.chinese } else { palette.english }
    let language : @teach.Language = if chinese { Chinese } else { English }
    let lessons = @teach.lessons(cube_of(cube, chinese), first=U)
    let list : Array[Json] = [
      for lesson in lessons => {
        {
          "stage": lesson.stage.title(language~),
          "setup": lesson.setup.to_string(),
          "alg": lesson.alg.to_string(),
          "text": lesson.explain(language~, name=f => names[f.index()]),
        }
      }
    ]
    {
      "turns": @teach.whole_solution(lessons).length(),
      "lessons": Json::array(list),
    }
  })
}

///|
/// How somebody solved a cube: `{ "turns": 87, "solved": true, "bottom": "…",
/// "stages": [{ "name": "…", "turns": 12, "after": 12 }, …] }`. The stages are
/// those of the layer-by-layer method, and `bottom` is the colour of the side
/// the solver began with.
#export_name("review")
pub fn review(cube : String, alg : String, chinese : Bool) -> String {
  answer(() => {
    let cube = cube_of(cube, chinese)
    let alg = @notation.parse(alg)
    let found = @teach.review(cube, alg)
    let palette = @draw.Palette::new()
    let names = if chinese { palette.chinese } else { palette.english }
    let language : @teach.Language = if chinese { Chinese } else { English }
    let mut before = 0
    let stages : Array[Json] = []
    for mark in found.marks {
      stages.push({
        "name": mark.stage.title(language~),
        "turns": mark.after - before,
        "after": mark.after,
      })
      before = mark.after
    }
    {
      "turns": alg.expand().fold(init=0, (n, t) => n + t.cost()),
      "solved": alg.apply(cube).is_solved(),
      "bottom": names[found.bottom.index()],
      "stages": Json::array(stages),
    }
  })
}

///|
/// Everything a moving picture needs. `states` holds the cube before the first
/// turn and after each one, as it is seen: 54 letters that name the colours of
/// the stickers. Each entry of `turns` tells which layers go round which axis:
///
/// - `axis`: 0 for left-right, 1 for down-up, 2 for back-front
/// - `layers`: a list of -1, 0 and 1 along that axis
/// - `quarters`: quarter turns, positive when they are anticlockwise for
///   somebody who looks against the axis
/// - `arrows`: pairs of sticker numbers, see `@draw.arrows`
/// - `say`: the turn in everyday words
#export_name("film")
pub fn film(cube : String, alg : String, chinese : Bool) -> String {
  answer(() => {
    let mut cube = cube_of(cube, chinese)
    let mut hold = @notation.Hold::new()
    let states : Array[Json] = [Json::string(seen(cube, hold))]
    let turns : Array[Json] = []
    for t in @notation.parse(alg).expand() {
      let (moves, next) = hold.follow(t)
      cube = cube.apply(moves)
      hold = next
      states.push(Json::string(seen(cube, hold)))
      let (axis, layers, direction) = motion(t.grip)
      let quarters = if t.turns == 3 { -1 } else { t.turns }
      turns.push({
        "name": t.to_string(),
        "axis": axis,
        "layers": layers,
        "quarters": quarters * direction,
        "arrows": @draw.arrows(t).map(a => [a.0, a.1]),
        "say": @teach.say(t, language=if chinese { Chinese } else { English }),
      })
    }
    { "states": Json::array(states), "turns": Json::array(turns) }
  })
}

///|
/// Where the 54 stickers are, see `@mooncube.sticker_position`.
#export_name("places")
pub fn places() -> String {
  Json::array(
    [
      for i in 0..<54 => {
        let (x, y, z) = @mooncube.sticker_position(i)
        ([x, y, z] : Json)
      }
    ],
  ).stringify()
}

///|
/// A still picture of a state of `film`, for browsers without WebGL. `turn` is
/// the turn that comes next, or nothing.
#export_name("picture")
pub fn picture(state : String, turn : String, size : Double) -> String {
  try {
    // the centres name the colours, so the hold can be read from them
    let cube = @mooncube.Cube::from_facelets(state)
    let palette = @draw.Palette::new()
    let colors = FixedArray::makei(6, i => {
      let letter = state.unsafe_get(i * 9 + 4).unsafe_to_char()
      palette.colors["URFDLB".find(letter.to_string()).unwrap()]
    })
    match @notation.parse(turn).expand() {
      [] => @draw.solid(cube, size~, palette={ ..palette, colors, })
      [turn, ..] =>
        @draw.solid(cube, size~, palette={ ..palette, colors, }, turn~)
    }
  } catch {
    _ => ""
  }
}

///|
/// The colours of the stickers for somebody who holds the cube like this.
fn seen(cube : @mooncube.Cube, hold : @notation.Hold) -> String {
  let sb = StringBuilder()
  for f in cube.under(hold.symmetry()).stickers() {
    sb.write_char(hold.centre(f).letter())
  }
  sb.to_string()
}

///|
/// Axis, layers and direction of one clockwise quarter turn.
fn motion(grip : @notation.Grip) -> (Int32, Array[Int32], Int32) {
  fn axis(f : @mooncube.Face) -> (Int32, Int32) {
    match f {
      R => (0, 1)
      L => (0, -1)
      U => (1, 1)
      D => (1, -1)
      F => (2, 1)
      B => (2, -1)
    }
  }

  match grip {
    Outer(f) => {
      let (a, side) = axis(f)
      (a, [side], -side)
    }
    Wide(f) => {
      let (a, side) = axis(f)
      (a, [side, 0], -side)
    }
    M => (0, [0], 1)
    E => (1, [0], 1)
    S => (2, [0], -1)
    X => (0, [-1, 0, 1], -1)
    Y => (1, [-1, 0, 1], -1)
    Z => (2, [-1, 0, 1], -1)
  }
}

///|
/// Reads a cube from 162 numbers, red, green and blue of each sticker:
/// `{ "cube": "…", "confidence": 0.7 }`.
#export_name("read")
pub fn read(numbers : FixedArray[Int32]) -> String {
  answer(() => {
    let colors = [
      for i in 0..<(numbers.length() / 3) => {
        (numbers[i * 3], numbers[i * 3 + 1], numbers[i * 3 + 2])
      }
    ]
    let found = @scan.read(colors)
    { "cube": found.cube.to_facelets(), "confidence": found.confidence }
  })
}
