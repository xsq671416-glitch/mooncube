///|
/// The moment a stage was finished in somebody's solution.
pub(all) struct Mark {
  stage : Stage
  /// Length of the solution up to there, rotations not counted.
  after : Int32
}

///|
/// What `review` finds out about a solution.
pub(all) struct Review {
  /// The side on which the solver built the first layer.
  bottom : @mooncube.Face
  /// The stages that were reached, in order. Stages that were finished by the
  /// same turn have the same number.
  marks : Array[Mark]
}

///|
/// Watches a solution and tells when the cross, the first two layers and the
/// steps of the last layer were finished. It works for the layer-by-layer
/// method and for CFOP, whichever side the solver began with and however often
/// the cube was turned over on the way.
pub fn review(cube : @mooncube.Cube, solution : @notation.Alg) -> Review {
  let states = [(cube, 0)]
  let mut now = cube
  let mut length = 0
  let mut hold = @notation.Hold::new()
  for t in solution.expand() {
    let (moves, next) = hold.follow(t)
    hold = next
    now = now.apply(moves)
    length += t.cost()
    states.push((now, length))
  }
  // Every side is tried as the bottom. The one where the first two layers were
  // ready first is the one the solver had in mind.
  let mut best : Review = { bottom: D, marks: [], }
  let mut best_time = (1000000, 1000000)
  for i in 0..<6 {
    let bottom = @mooncube.Face::from_index((i + 3) % 6)
    let (_, hold) = @notation.to_moves(turn_down(bottom).expand())
    let marks = marks_from(states, hold.symmetry())
    let time = (time_of(marks, SecondLayer), time_of(marks, Cross))
    if time < best_time {
      best = { bottom, marks, }
      best_time = time
    }
  }
  best
}

///|
fn marks_from(
  states : Array[(@mooncube.Cube, Int32)],
  side : @mooncube.Symmetry,
) -> Array[Mark] {
  let marks = []
  let mut at = 0
  for stage in Stage::all() {
    // a later stage cannot be finished before an earlier one
    while at < states.length() && !stage.is_done(states[at].0.under(side)) {
      at += 1
    }
    if at == states.length() {
      break
    }
    marks.push({ stage, after: states[at].1, })
  }
  marks
}

///|
fn time_of(marks : Array[Mark], stage : Stage) -> Int32 {
  for m in marks {
    if m.stage == stage {
      return m.after
    }
  }
  999999
}
