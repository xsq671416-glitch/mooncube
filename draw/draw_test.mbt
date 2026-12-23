///|
fn cube(text : String) -> @mooncube.Cube raise {
  @notation.parse(text).apply(@mooncube.Cube::solved())
}

///|
fn count(text : String, part : String) -> Int32 {
  text.split(part).count() - 1
}

///|
test "net" {
  let s = @draw.net(cube("R U R' U'"))
  assert_eq(count(s, "<rect"), 60)
  assert_true(s.has_prefix("<svg ") && s.has_suffix("</svg>"))
  // nine stickers of each colour
  assert_eq(count(s, "#c8313a"), 9)
}

///|
test "solid view" {
  let c = cube("R U R' U'")
  let plain = @draw.solid(c)
  assert_eq(count(plain, "<polygon"), 30)
  assert_eq(count(plain, "<path"), 0)
  let turn = @notation.parse("R2").expand()[0]
  assert_eq(count(@draw.solid(c, turn~), "<path"), 2)
  let one = @draw.solid(c, shown=i => i == 4)
  assert_eq(count(one, "#9aa0a8"), 26 * 2)
}

///|
test "sheet" {
  let s = @draw.sheet(cube("U R' U'"), @notation.parse("U R U'"))
  assert_eq(count(s, "<text"), 4)
  assert_true(s.contains(">1. U<"))
  // a cube turned over keeps its colours: x2 brings yellow to the top
  let s = @draw.sheet(cube(""), @notation.parse("x2"))
  assert_eq(count(s, "#f5cf2c"), 9 * 2)
}

///|
test "terminal" {
  inspect(
    @draw.terminal(cube("F"), color=false),
    content=(
      #|       U U U  
      #|       U U U  
      #|       L L L  
      #|L L D  F F F  U R R  B B B  
      #|L L D  F F F  U R R  B B B  
      #|L L D  F F F  U R R  B B B  
      #|       R R R  
      #|       D D D  
      #|       D D D  
      #|
    ),
  )
}
