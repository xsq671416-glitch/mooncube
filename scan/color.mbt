///|
/// A colour as people see it, in CIE L*a*b* coordinates: equal distances look
/// about equally different. Lightness counts less here, because the six sides
/// of a cube are never lit alike.
priv struct Tone {
  l : Double
  a : Double
  b : Double
}

///|
let lightness_weight : Double = 0.45

///|
/// An amount of red, green and blue light. Unlike the numbers in a photo,
/// amounts of light can be added, and half the light means half the numbers.
priv struct Light {
  r : Double
  g : Double
  b : Double
}

///|
/// From an sRGB colour with parts from 0 to 255.
fn Light::from_rgb(rgb : (Int32, Int32, Int32)) -> Light {
  fn part(v : Int32) -> Double {
    let x = @cmp.maximum(0, @cmp.minimum(255, v)).to_double() / 255
    if x <= 0.04045 {
      x / 12.92
    } else {
      @math.pow((x + 0.055) / 1.055, 2.4)
    }
  }

  { r: part(rgb.0), g: part(rgb.1), b: part(rgb.2), }
}

///|
fn Light::times(self : Light, k : Double) -> Light {
  { r: self.r * k, g: self.g * k, b: self.b * k, }
}

///|
fn Light::dot(self : Light, other : Light) -> Double {
  self.r * other.r + self.g * other.g + self.b * other.b
}

///|
fn Light::tone(self : Light) -> Tone {
  fn f(t : Double) -> Double {
    if t > 0.008856 {
      @math.cbrt(t)
    } else {
      7.787 * t + 16.0 / 116
    }
  }

  let { r, g, b, } = self
  let x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505)
  let y = f(0.2126 * r + 0.7152 * g + 0.0722 * b)
  let z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089)
  { l: (116 * y - 16) * lightness_weight, a: 500 * (x - y), b: 200 * (y - z), }
}

///|
/// How badly two colours fit: the square of their distance, but never more
/// than `glare`. A sticker that shows a reflection fits no colour at all, and
/// then it should not matter much which one it is given.
fn Tone::away(self : Tone, other : Tone) -> Double {
  let l = self.l - other.l
  let a = self.a - other.a
  let b = self.b - other.b
  let square = l * l + a * a + b * b
  square / (1.0 + square / glare)
}

///|
let glare : Double = 400

///|
/// How far a sticker can be trusted when the look of its colour is measured,
/// from 1 for a perfect fit to almost 0 for a reflection.
fn Tone::trust(self : Tone, other : Tone) -> Double {
  let rest = 1.0 - self.away(other) / glare
  rest * rest
}
