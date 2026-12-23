///|
/// The unfolded cube for a terminal that knows 24 bit colours. With
/// `color=false` letters are used instead.
pub fn terminal(
  cube : @mooncube.Cube,
  color~ : Bool = true,
  palette~ : Palette = Palette::new(),
) -> String {
  let s = cube.stickers()
  let sb = StringBuilder()
  fn row(face : Int32, r : Int32) -> Unit {
    for c in 0..<3 {
      let f = s[face * 9 + r * 3 + c]
      if color {
        let (red, green, blue) = rgb(palette.color(f))
        sb.write_string("\u{1b}[48;2;\{red};\{green};\{blue}m  \u{1b}[0m")
      } else {
        sb.write_char(f.letter())
        sb.write_char(' ')
      }
    }
    sb.write_char(' ')
  }

  for r in 0..<3 {
    sb.write_string("       ")
    row(0, r)
    sb.write_char('\n')
  }
  for r in 0..<3 {
    for f in [4, 2, 1, 5] {
      row(f, r)
    }
    sb.write_char('\n')
  }
  for r in 0..<3 {
    sb.write_string("       ")
    row(3, r)
    sb.write_char('\n')
  }
  sb.to_string()
}

///|
/// Reads `#rrggbb`; anything else is black.
fn rgb(text : String) -> (Int32, Int32, Int32) {
  let d = []
  for c in text {
    match c {
      '0'..<='9' => d.push(c.to_int() - 48)
      'a'..<='f' => d.push(c.to_int() - 87)
      'A'..<='F' => d.push(c.to_int() - 55)
      _ => ()
    }
  }
  if d is [a, b, c, d, e, f] {
    (a * 16 + b, c * 16 + d, e * 16 + f)
  } else {
    (0, 0, 0)
  }
}
