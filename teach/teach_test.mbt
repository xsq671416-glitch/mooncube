///|
fn cube(text : String) -> @mooncube.Cube raise {
  @notation.parse(text).apply(@mooncube.Cube::solved())
}

///|
test "a solved cube needs no lesson" {
  assert_true(@teach.next_lesson(@mooncube.Cube::solved()) is None)
  assert_true(@teach.lessons(@mooncube.Cube::solved(), first=U).is_empty())
}

///|
test "random cubes are solved stage by stage" {
  let rand = @random.Rand::chacha8(seed=b"teach-teach-teach-teach-teach-te")
  let mut turns = 0
  let mut most = 0
  let n = 300
  for k in 0..<n {
    let c = @solver.random_cube(rand)
    let first = @mooncube.Face::from_index(k % 6)
    let lessons = @teach.lessons(c, first~)
    let all = @teach.whole_solution(lessons)
    assert_true(all.apply(c).is_solved())
    // no stage is ever started twice
    for i in 1..<lessons.length() {
      assert_true(lessons[i - 1].stage <= lessons[i].stage)
    }
    turns += all.length()
    most = @cmp.maximum(most, all.length())
  }
  inspect(turns / n, content="117")
  inspect(most, content="158")
}

///|
/// The colour (centre name) of a sticker, by its number.
fn sticker(c : @mooncube.Cube, i : Int32) -> @mooncube.Face {
  c.stickers()[i]
}

///|
test "what a lesson says about the cube is true" {
  let rand = @random.Rand::chacha8(seed=b"truth-truth-truth-truth-truth-tr")
  for _ in 0..<200 {
    let mut view = @solver.random_cube(rand)
    while @teach.next_lesson(view) is Some(lesson) {
      let (moves, hold) = @notation.to_moves(lesson.setup.expand())
      let c = view.apply(moves).under(hold.symmetry())
      // stickers of the top layer, seen from the front:
      // up 0-8, right side 9 10 11, front 18 19 20, left 36 37 38
      let ok = match lesson.case {
        CornerRight =>
          sticker(c, 9) == D && sticker(c, 8) == R && sticker(c, 20) == F
        CornerFront =>
          sticker(c, 20) == D && sticker(c, 8) == F && sticker(c, 9) == R
        CornerUp =>
          sticker(c, 8) == D && sticker(c, 9) == F && sticker(c, 20) == R
        EdgeRight => sticker(c, 19) == F && sticker(c, 7) == R
        EdgeLeft => sticker(c, 19) == F && sticker(c, 7) == L
        Dot => ![1, 3, 5, 7].iter().any(i => sticker(c, i) == U)
        Elbow => sticker(c, 1) == U && sticker(c, 3) == U && sticker(c, 5) != U
        Line => sticker(c, 3) == U && sticker(c, 5) == U && sticker(c, 1) != U
        OneCorner => sticker(c, 6) == U && sticker(c, 8) != U
        NoCorner => sticker(c, 38) == U
        TwoCorners => sticker(c, 18) == U
        Pair => sticker(c, 36) == sticker(c, 38)
        ThreeEdges => sticker(c, 45) == sticker(c, 46)
        _ => true
      }
      assert_true(ok)
      let (moves, hold) = @notation.to_moves(lesson.alg.expand())
      view = c.apply(moves).under(hold.symmetry())
    }
    assert_true(view.is_solved())
  }
}

///|
test "words of a lesson" {
  let name = (f : @mooncube.Face) => {
    match f {
      U => "white"
      R => "red"
      F => "green"
      D => "yellow"
      L => "orange"
      B => "blue"
    }
  }
  let c = cube("R U' R'")
  let lessons = @teach.lessons(c)
  inspect(lessons.length(), content="1")
  inspect(@teach.whole_solution(lessons), content="R U R'")
  inspect(
    lessons[0].explain(name~),
    content="The yellow-green-red corner is right above its place and yellow looks to the right. R lifts the empty place up, U pushes the corner into it, R' takes both down.",
  )
  inspect(
    lessons[0].explain(language=Chinese),
    content="DFR角块就在目标位置的正上方，D朝右。R 把空位抬上来，U 把角块推进去，R' 再一起放下去。",
  )
  // every stage has a name in both languages
  for stage in @teach.Stage::all() {
    assert_false(stage.title() == stage.title(language=Chinese))
  }
}

///|
test "the best cross takes at most 8 moves" {
  let rand = @random.Rand::chacha8(seed=b"cross-cross-cross-cross-cross-cr")
  for _ in 0..<40 {
    let c = @solver.random_cube(rand)
    let moves = @teach.best_cross(c)
    assert_true(moves.length() <= 8)
    assert_true(@teach.Stage::is_done(Cross, c.apply(moves)))
  }
}

///|
test "review of a solution" {
  // scramble and solution by hand: cross, four pairs, OLL and PLL
  let c = @solver.random_cube(
    @random.Rand::chacha8(seed=b"review-review-review-review-revi"),
  )
  let lessons = @teach.lessons(c, first=U)
  let r = @teach.review(c, @teach.whole_solution(lessons))
  assert_true(r.bottom == U)
  let mut length = 0
  for m in r.marks {
    // the review finds the same borders as the teacher who made the solution
    length = 0
    for l in lessons {
      if l.stage <= m.stage {
        length += l.whole().length()
      }
    }
    if m.stage != TopCorners {
      assert_true(m.after <= length)
    }
  }
  assert_eq(r.marks.length(), 7)
  assert_eq(r.marks[6].after, length)
}
