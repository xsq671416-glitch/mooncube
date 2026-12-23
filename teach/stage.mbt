///|
/// The seven steps of the layer-by-layer method that most people learn first.
/// The first layer is built on the bottom, the last one is on top.
#derive(Eq, Compare)
pub(all) enum Stage {
  /// four edges of the bottom layer
  Cross
  /// four corners of the bottom layer
  FirstLayer
  /// four edges of the middle layer
  SecondLayer
  /// the top edges show the top colour
  TopCross
  /// the top corners show it too
  TopFace
  /// the top corners stand in the right order
  TopCorners
  /// so do the top edges: finished
  TopEdges
}

///|
pub impl Show for Stage with fn output(self, logger) {
  logger.write_string(
    match self {
      Cross => "cross"
      FirstLayer => "first layer"
      SecondLayer => "second layer"
      TopCross => "top cross"
      TopFace => "top face"
      TopCorners => "top corners"
      TopEdges => "top edges"
    },
  )
}

///|
/// The stages in the order in which they are done.
pub fn Stage::all() -> Array[Stage] {
  [Cross, FirstLayer, SecondLayer, TopCross, TopFace, TopCorners, TopEdges]
}

///|
fn edge_home(c : @mooncube.Cube, i : Int32) -> Bool {
  c.edge_at(i) == i && c.edge_flip(i) == 0
}

///|
fn corner_home(c : @mooncube.Cube, i : Int32) -> Bool {
  c.corner_at(i) == i && c.corner_twist(i) == 0
}

///|
fn all_of(from : Int32, to : Int32, f : (Int32) -> Bool) -> Bool {
  for i in from..<to {
    if !f(i) {
      break false
    }
  } nobreak {
    true
  }
}

///|
/// How far the top layer still has to be turned to put its corners in place,
/// or `None` if they are in the wrong order.
fn top_offset(c : @mooncube.Cube) -> Int32? {
  let d = c.corner_at(0)
  if all_of(0, 4, i => c.corner_at(i) == (i + d) % 4) {
    Some(d)
  } else {
    None
  }
}

///|
/// Is this stage finished, and all the ones before it? The order of the top
/// layer is judged on its own, so it may still need a turn, except at the very
/// end.
pub fn Stage::is_done(self : Stage, cube : @mooncube.Cube) -> Bool {
  let here = match self {
    Cross => return all_of(4, 8, i => edge_home(cube, i))
    FirstLayer => all_of(4, 8, i => corner_home(cube, i))
    SecondLayer => all_of(8, 12, i => edge_home(cube, i))
    TopCross => all_of(0, 4, i => cube.edge_flip(i) == 0)
    TopFace => all_of(0, 4, i => cube.corner_twist(i) == 0)
    TopCorners => top_offset(cube) is Some(_)
    TopEdges => return cube.is_solved()
  }
  here && all_before(self).is_done(cube)
}

///|
fn all_before(stage : Stage) -> Stage {
  match stage {
    TopEdges => TopCorners
    TopCorners => TopFace
    TopFace => TopCross
    TopCross => SecondLayer
    SecondLayer => FirstLayer
    _ => Cross
  }
}

///|
/// The stage to work on now, or `None` for a solved cube.
pub fn Stage::of(cube : @mooncube.Cube) -> Stage? {
  for s in Stage::all() {
    if !s.is_done(cube) {
      return Some(s)
    }
  }
  None
}
