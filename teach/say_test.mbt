///|
/// Does the cube really move the way the words say? The turn is done on a
/// solved cube, and then the colours tell where things went.
fn moved(text : String) -> String raise {
  let (moves, hold) = @notation.to_moves(@notation.parse(text).expand())
  let c = @mooncube.Cube::solved().apply(moves).under(hold.symmetry())
  // real colour of a sticker, seen by somebody who did the turn
  fn at(i : Int32) -> @mooncube.Face {
    hold.centre(c.stickers()[i])
  }

  fn has(face : Int32, color : @mooncube.Face) -> Bool {
    for i in 0..<9 {
      if at(face * 9 + i) == color {
        break true
      }
    } nobreak {
      false
    }
  }

  if has(0, F) {
    "up"
  } else if has(3, F) {
    "down"
  } else if has(4, F) {
    "left"
  } else if has(1, F) {
    "right"
  } else if has(1, U) {
    " clockwise"
  } else {
    "anticlockwise"
  }
}

///|
test "the words are right" {
  for
    letter in [
      "U", "R", "F", "D", "L", "B", "Uw", "Rw", "Fw", "Dw", "Lw", "Bw", "M", "E",
      "S", "x", "y", "z",
    ] {
    for text in [letter, letter + "'"] {
      let words = @teach.say(@notation.parse(text).expand()[0])
      assert_true(words.contains(moved(text)))
    }
  }
}

///|
test "examples" {
  fn both(text : String) -> String raise {
    let turn = @notation.parse(text).expand()[0]
    @teach.say(turn) + " / " + @teach.say(turn, language=Chinese)
  }

  inspect(
    both("R"),
    content="Turn the right layer up / 右边那层往上转一下",
  )
  inspect(
    both("U'"),
    content="Turn the top layer to the right / 顶层往右转一下",
  )
  inspect(
    both("F2"),
    content="Turn the front layer twice / 前面那层转两下",
  )
  inspect(
    both("y"),
    content="Turn the whole cube to the left / 整个魔方往左转一下",
  )
}
