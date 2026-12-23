///|
/// Says a turn in everyday words, for people who do not know the letters.
/// Directions are meant for somebody who looks at the front of the cube.
pub fn say(turn : @notation.Turn, language? : Language = English) -> String {
  let english = language == English
  let twice = turn.turns == 2
  let back = turn.turns == 3
  // what moves, and which way one clockwise quarter turn goes
  let (zh, en, way) = match turn.grip {
    Outer(R) => ("右边那层", "the right layer", Up)
    Outer(L) => ("左边那层", "the left layer", Down)
    Outer(U) => ("顶层", "the top layer", Left)
    Outer(D) => ("底层", "the bottom layer", Right)
    Outer(F) => ("前面那层", "the front layer", Clockwise)
    Outer(B) => ("后面那层", "the back layer", Anticlockwise)
    Wide(R) => ("右边两层", "the two right layers", Up)
    Wide(L) => ("左边两层", "the two left layers", Down)
    Wide(U) => ("上面两层", "the two top layers", Left)
    Wide(D) => ("下面两层", "the two bottom layers", Right)
    Wide(F) => ("前面两层", "the two front layers", Clockwise)
    Wide(B) => ("后面两层", "the two back layers", Anticlockwise)
    M => ("中间那列", "the middle column", Down)
    E => ("中间那行", "the middle row", Right)
    S => (
      "前后之间那层",
      "the layer between front and back",
      Clockwise,
    )
    X => ("整个魔方", "the whole cube", Up)
    Y => ("整个魔方", "the whole cube", Left)
    Z => ("整个魔方", "the whole cube", Clockwise)
  }
  let way = if back { way.opposite() } else { way }
  match (english, twice) {
    (true, true) => "Turn \{en} twice"
    (true, false) => "Turn \{en} \{way.english()}"
    (false, true) => "\{zh}转两下"
    (false, false) => "\{zh}\{way.chinese()}转一下"
  }
}

///|
priv enum Way {
  Up
  Down
  Left
  Right
  Clockwise
  Anticlockwise
}

///|
fn Way::opposite(self : Way) -> Way {
  match self {
    Up => Down
    Down => Up
    Left => Right
    Right => Left
    Clockwise => Anticlockwise
    Anticlockwise => Clockwise
  }
}

///|
fn Way::english(self : Way) -> String {
  match self {
    Up => "up"
    Down => "down"
    Left => "to the left"
    Right => "to the right"
    Clockwise => "clockwise"
    Anticlockwise => "anticlockwise"
  }
}

///|
fn Way::chinese(self : Way) -> String {
  match self {
    Up => "往上"
    Down => "往下"
    Left => "往左"
    Right => "往右"
    Clockwise => "顺时针"
    Anticlockwise => "逆时针"
  }
}
