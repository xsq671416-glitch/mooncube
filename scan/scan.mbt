///|
/// Colours could not be read.
pub(all) suberror ScanError {
  /// 54 colours are needed; this is how many there were.
  WrongNumber(Int32)
}

///|
pub impl Show for ScanError with fn output(self, logger) {
  let WrongNumber(n) = self
  logger.write_string("expected 54 colours, got \{n}")
}

///|
/// What a scan gives.
pub(all) struct Scan {
  cube : @mooncube.Cube
  /// How clear the colours were: 1 means that every sticker looks exactly like
  /// the other stickers of its colour, 0 means that the result is a guess.
  /// Below about 0.3 it is better to scan again.
  confidence : Double
}

///|
/// One place for a corner or an edge, with the numbers of its stickers and the
/// price of every piece in it.
priv struct Place {
  stickers : Array[Int32]
  /// price[piece][turned]
  price : Array[Array[Double]]
}

///|
/// Stickers of each corner and edge place in the usual order (URF UFL ULB UBR
/// DFR DLF DBL DRB, then UR UF UL UB DR DF DL DB FR FL BL BR), found from the
/// geometry of the cube: stickers of one piece touch the same cubie.
let places : (Array[Array[Int32]], Array[Array[Int32]]) = {
  fn cubie(i : Int32) -> (Int32, Int32, Int32) {
    let (x, y, z) = @mooncube.sticker_position(i)
    fn inside(v : Int32) -> Int32 {
      if v > 1 {
        1
      } else if v < -1 {
        -1
      } else {
        v
      }
    }

    (inside(x), inside(y), inside(z))
  }

  // the first sticker of each piece, then the others clockwise
  let corners = [
    [8, 9, 20],
    [6, 18, 38],
    [0, 36, 47],
    [2, 45, 11],
    [29, 26, 15],
    [27, 44, 24],
    [33, 53, 42],
    [35, 17, 51],
  ]
  let edges = [
    [5, 10],
    [7, 19],
    [3, 37],
    [1, 46],
    [32, 16],
    [28, 25],
    [30, 43],
    [34, 52],
    [23, 12],
    [21, 41],
    [50, 39],
    [48, 14],
  ]
  for group in [corners, edges] {
    for piece in group {
      for s in piece {
        guard cubie(s) == cubie(piece[0]) else { abort("wrong sticker table") }
      }
    }
  }
  (corners, edges)
}

///|
fn Place::new(
  stickers : Array[Int32],
  homes : Array[Array[Int32]],
  tones : Array[Tone],
  centres : Array[Tone],
) -> Place {
  let n = stickers.length()
  let price = homes.map(home => {
    Array::makei(n, turned => {
      let mut sum = 0.0
      for k in 0..<n {
        // sticker k of the piece shows at position k + turned
        sum += tones[stickers[(k + turned) % n]].away(centres[home[k] / 9])
      }
      sum
    })
  })
  { stickers, price, }
}

///|
fn smallest(values : Array[Double]) -> Int32 {
  let mut best = 0
  for i, x in values {
    if x < values[best] {
      best = i
    }
  }
  best
}

///|
/// Which piece is where and how it is turned, for all corners or all edges.
priv struct Layout {
  places : Array[Place]
  pieces : Array[Int32]
  turned : Array[Int32]
}

///|
fn Layout::new(places : Array[Place]) -> Layout {
  let cost = places.map(p => p.price.map(row => row[smallest(row)]))
  let pieces = assign(cost)
  let turned = [ for i, p in places => smallest(p.price[pieces[i]]) ]
  { places, pieces, turned, }
}

///|
/// All turns together have to be a multiple of three for corners and of two
/// for edges. If they are not, turns the pieces for which that costs least.
fn Layout::settle_turns(self : Layout) -> Unit {
  let n = self.places[0].stickers.length()
  let off = self.turned.fold(init=0, (a, b) => a + b) % n
  if off == 0 {
    return
  }
  // turning one piece by n - off, or two pieces by off (for corners)
  fn extra(i : Int32, by : Int32) -> Double {
    let row = self.places[i].price[self.pieces[i]]
    row[(self.turned[i] + by) % n] - row[self.turned[i]]
  }

  let count = self.places.length()
  let one = [ for i in 0..<count => extra(i, n - off) ]
  let first = smallest(one)
  let mut cost = one[first]
  let mut change = [(first, n - off)]
  if n == 3 {
    for i in 0..<count {
      for j in 0..<i {
        let c = extra(i, off) + extra(j, off)
        if c < cost {
          cost = c
          change = [(i, off), (j, off)]
        }
      }
    }
  }
  for c in change {
    let (i, by) = c
    self.turned[i] = (self.turned[i] + by) % n
  }
}

///|
/// The cheapest way to exchange two pieces: the extra price, the two places
/// and how the pieces are turned after it. Together the two pieces stay turned
/// by as much as before, so that the rule of `settle_turns` still holds.
fn Layout::cheapest_swap(self : Layout) -> (Double, Int32, Int32, Int32, Int32) {
  let n = self.places[0].stickers.length()
  let mut best = (1.0e18, 0, 0, 0, 0)
  for i in 0..<self.places.length() {
    for j in 0..<i {
      let (p, q) = (self.pieces[i], self.pieces[j])
      let old = self.places[i].price[p][self.turned[i]] +
        self.places[j].price[q][self.turned[j]]
      let sum = self.turned[i] + self.turned[j]
      for a in 0..<n {
        let b = (sum - a + n) % n
        let cost = self.places[i].price[q][a] + self.places[j].price[p][b] - old
        if cost < best.0 {
          best = (cost, i, j, a, b)
        }
      }
    }
  }
  best
}

///|
fn Layout::swap(
  self : Layout,
  change : (Double, Int32, Int32, Int32, Int32),
) -> Unit {
  let (_, i, j, a, b) = change
  let p = self.pieces[i]
  self.pieces[i] = self.pieces[j]
  self.pieces[j] = p
  self.turned[i] = a
  self.turned[j] = b
}

///|
fn odd(p : Array[Int32]) -> Bool {
  let mut n = 0
  for i in 0..<p.length() {
    for j in 0..<i {
      if p[j] > p[i] {
        n += 1
      }
    }
  }
  n % 2 == 1
}

///|
/// The possible cube whose stickers fit the given colours best, when the six
/// colours look like `centres`.
fn best_cube(tones : Array[Tone], centres : Array[Tone]) -> @mooncube.Cube {
  let (corner_homes, edge_homes) = places
  let corners = Layout::new(
    corner_homes.map(s => Place::new(s, corner_homes, tones, centres)),
  )
  let edges = Layout::new(
    edge_homes.map(s => Place::new(s, edge_homes, tones, centres)),
  )
  corners.settle_turns()
  edges.settle_turns()
  if odd(corners.pieces) != odd(edges.pieces) {
    let a = corners.cheapest_swap()
    let b = edges.cheapest_swap()
    if a.0 < b.0 {
      corners.swap(a)
    } else {
      edges.swap(b)
    }
  }
  @mooncube.Cube::from_pieces(
    corners=corners.pieces,
    twists=corners.turned,
    edges=edges.pieces,
    flips=edges.turned,
  ) catch {
    _ => abort("the rules have been settled")
  }
}

///|
/// Reads a cube from the colours of its 54 stickers, for example the middle of
/// each sticker in six photos. The order is the one of `Cube::from_facelets`:
/// U R F D L B, each face row by row. Each colour is red, green and blue from
/// 0 to 255. No calibration is needed: the six centres tell what the colours
/// look like today.
///
/// Red and orange or white and yellow are easily confused when every sticker
/// is judged alone. This function looks for whole pieces instead. Every piece
/// exists once, there is no white-yellow edge, and a cube that somebody has
/// turned obeys the rules checked by `Cube::from_pieces`. Among all cubes that
/// are possible, one is taken whose colours fit the photos best.
///
/// This is done several times. Each round uses the result of the last one to
/// find out how bright each side was and what each colour really looks like.
pub fn read(colors : ArrayView[(Int32, Int32, Int32)]) -> Scan raise ScanError {
  if colors.length() != 54 {
    raise WrongNumber(colors.length())
  }
  let seen = [ for c in colors => Light::from_rgb(c) ]
  // how much light fell on each side, compared with the average
  let bright = FixedArray::make(6, 1.0)
  let mut lights = seen
  let mut centres = [ for f in 0..<6 => seen[f * 9 + 4] ]
  let mut cube = @mooncube.Cube::solved()
  for round in 0..<8 {
    let found = best_cube(lights.map(x => x.tone()), centres.map(x => x.tone()))
    if round > 0 && found == cube {
      break
    }
    cube = found
    let faces = [ for f in cube.stickers() => f.index() ]
    for _ in 0..<4 {
      let trust = Array::makei(54, i => {
        lights[i].tone().trust(centres[faces[i]].tone()) + 0.001
      })
      centres = Array::makei(6, f => average(lights, trust, i => faces[i] == f))
      let mut sum = 0.0
      for side in 0..<6 {
        let mut a = 0.0
        let mut b = 0.0
        for i in (side * 9)..<(side * 9 + 9) {
          let c = centres[faces[i]]
          a += seen[i].dot(c) * trust[i]
          b += c.dot(c) * trust[i]
        }
        bright[side] = @cmp.maximum(a / (b + 0.000001), 0.02)
        sum += bright[side]
      }
      for side in 0..<6 {
        bright[side] = bright[side] * 6 / sum
      }
      lights = Array::makei(54, i => seen[i].times(1 / bright[i / 9]))
    }
  }
  let faces = [ for f in cube.stickers() => f.index() ]
  {
    cube,
    confidence: confidence(
      lights.map(x => x.tone()),
      faces,
      centres.map(x => x.tone()),
    ),
  }
}

///|
fn average(
  lights : Array[Light],
  trust : Array[Double],
  chosen : (Int32) -> Bool,
) -> Light {
  let mut sum : Light = { r: 0, g: 0, b: 0, }
  let mut weight = 0.0
  for i, x in lights {
    if chosen(i) {
      let t = trust[i]
      sum = { r: sum.r + x.r * t, g: sum.g + x.g * t, b: sum.b + x.b * t, }
      weight += t
    }
  }
  sum.times(1 / weight)
}

///|
/// For every sticker, how much nearer it is to its own colour than to the next
/// best one; the most doubtful sticker counts.
fn confidence(
  tones : Array[Tone],
  shown : Array[Int32],
  centres : Array[Tone],
) -> Double {
  let mut worst = 1.0
  for i, t in tones {
    let own = t.away(centres[shown[i]]).sqrt()
    let mut other = 1.0e9
    for f in 0..<6 {
      if f != shown[i] {
        other = @cmp.minimum(other, t.away(centres[f]).sqrt())
      }
    }
    let clear = if own + other == 0 {
      0.0
    } else {
      (other - own) / (other + own)
    }
    worst = @cmp.minimum(worst, clear)
  }
  @cmp.maximum(worst, 0)
}
