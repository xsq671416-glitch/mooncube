///|
/// A number with at most two decimals, short enough for a drawing.
fn fmt(x : Double) -> String {
  let n = (x * 100.0).round().to_int()
  let sign = if n < 0 { "-" } else { "" }
  let n = n.abs()
  let whole = n / 100
  let rest = n % 100
  if rest == 0 {
    if whole == 0 {
      "0"
    } else {
      "\{sign}\{whole}"
    }
  } else if rest % 10 == 0 {
    "\{sign}\{whole}.\{rest / 10}"
  } else if rest < 10 {
    "\{sign}\{whole}.0\{rest}"
  } else {
    "\{sign}\{whole}.\{rest}"
  }
}

///|
fn escape(text : String) -> String {
  text
  .replace_all(old="&", new="&amp;")
  .replace_all(old="<", new="&lt;")
  .replace_all(old=">", new="&gt;")
}

///|
fn svg(
  width : Double,
  height : Double,
  title : String,
  body : String,
) -> String {
  let w = fmt(width)
  let h = fmt(height)
  "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\{w}\" height=\"\{h}\" viewBox=\"0 0 \{w} \{h}\" role=\"img\"><title>\{escape(title)}</title>\{body}</svg>"
}

///|
/// The unfolded cube as an SVG picture: U above F, D below it, L to the left,
/// R and B to the right. `size` is the width of one sticker.
pub fn net(
  cube : @mooncube.Cube,
  size~ : Double = 24,
  palette~ : Palette = Palette::new(),
) -> String {
  // column and row of each face, in the order U R F D L B
  let place : FixedArray[(Int32, Int32)] = [
    (1, 0),
    (2, 1),
    (1, 1),
    (1, 2),
    (0, 1),
    (3, 1),
  ]
  let gap = size * 0.12
  let side = size * 3 + gap * 4
  let step = side + gap * 1.5
  let sb = StringBuilder()
  let colors = cube.stickers()
  for f in 0..<6 {
    let (column, row) = place[f]
    let x = gap + column.to_double() * step
    let y = gap + row.to_double() * step
    sb.write_string(
      "<rect x=\"\{fmt(x)}\" y=\"\{fmt(y)}\" width=\"\{fmt(side)}\" height=\"\{fmt(side)}\" rx=\"\{fmt(gap * 1.5)}\" fill=\"\{palette.body}\"/>",
    )
    for i in 0..<9 {
      let sx = x + gap + (i % 3).to_double() * (size + gap)
      let sy = y + gap + (i / 3).to_double() * (size + gap)
      let color = palette.color(colors[f * 9 + i])
      sb.write_string(
        "<rect x=\"\{fmt(sx)}\" y=\"\{fmt(sy)}\" width=\"\{fmt(size)}\" height=\"\{fmt(size)}\" rx=\"\{fmt(gap)}\" fill=\"\{color}\"/>",
      )
    }
  }
  svg(
    gap * 2 + step * 3 + side,
    gap * 2 + step * 2 + side,
    cube.to_facelets(),
    sb.to_string(),
  )
}
