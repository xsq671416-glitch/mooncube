///|
/// Turns that keep a cube inside phase 2: U and D freely, the others only by
/// half turns. Numbers are `Move::index`.
let phase2_moves : FixedArray[Int32] = [0, 1, 2, 9, 10, 11, 4, 7, 13, 16]

///|
/// Where the pieces go in each of the 18 moves.
priv struct Effect {
  corners : FixedArray[Int32]
  twists : FixedArray[Int32]
  edges : FixedArray[Int32]
  flips : FixedArray[Int32]
}

///|
let effects : FixedArray[Effect] = FixedArray::makei(18, m => {
  let c = @mooncube.Cube::solved().turn(@mooncube.Move::from_index(m))
  {
    corners: FixedArray::makei(8, i => c.corner_at(i)),
    twists: FixedArray::makei(8, i => c.corner_twist(i)),
    edges: FixedArray::makei(12, i => c.edge_at(i)),
    flips: FixedArray::makei(12, i => c.edge_flip(i)),
  }
})

///|
/// Everything the search looks up. Nothing here depends on the cube that is
/// being solved.
priv struct Tables {
  // coordinate after a move: table[coordinate * 18 + move]
  twist : FixedArray[Int32]
  flip : FixedArray[Int32]
  slice : FixedArray[Int32]
  corner : FixedArray[Int32]
  // coordinate after a phase 2 move: table[coordinate * 10 + index]
  edge : FixedArray[Int32]
  four : FixedArray[Int32]
  // how many moves are needed at least to bring two coordinates home
  twist_slice : FixedArray[Byte]
  flip_slice : FixedArray[Byte]
  corner_four : FixedArray[Byte]
  edge_four : FixedArray[Byte]
}

///|
/// Fills a move table: `set` unpacks a coordinate, `after` gives the
/// coordinate reached by a move. Only the first turn of each face is worked
/// out on pieces; the second and third are looked up in the table itself.
fn move_table(
  size : Int32,
  moves : FixedArray[Int32],
  set : (Int32) -> Unit,
  after : (Effect) -> Int32,
) -> FixedArray[Int32] {
  let width = moves.length()
  let table = FixedArray::make(size * width, 0)
  let repeated = FixedArray::makei(width, k => {
    k > 0 && moves[k] % 3 > 0 && moves[k - 1] == moves[k] - 1
  })
  for r in 0..<size {
    set(r)
    for k in 0..<width {
      if !repeated[k] {
        table[r * width + k] = after(effects[moves[k]])
      }
    }
  }
  for k in 0..<width {
    if repeated[k] {
      let first = k - moves[k] % 3
      for r in 0..<size {
        table[r * width + k] = table[table[r * width + k - 1] * width + first]
      }
    }
  }
  table
}

///|
/// Distances from home for every pair of coordinates, found by going outwards
/// from the solved pair one move at a time.
fn distance_table(
  a : FixedArray[Int32],
  b : FixedArray[Int32],
  size_a : Int32,
  size_b : Int32,
  width : Int32,
) -> FixedArray[Byte] {
  let unknown = b'\xFF'
  let size = size_a * size_b
  let table = FixedArray::make(size, unknown)
  table[0] = b'\x00'
  let rows = FixedArray::make(width, 0)
  let mut left = size - 1
  let mut border = 1
  for last = b'\x00'; left > 0; last = last + b'\x01' {
    let next = last + b'\x01'
    // Early on, step outwards from the few pairs at the border. Later, when
    // most pairs are known, it is quicker to ask each unknown pair whether it
    // touches the border.
    let outwards = border < left / 4
    let mut found = 0
    let wanted = if outwards { last } else { unknown }
    for x in 0..<size_a {
      for k in 0..<width {
        rows[k] = a[x * width + k] * size_b
      }
      for y in 0..<size_b {
        let at = x * size_b + y
        if table[at] != wanted {
          continue
        }
        for k in 0..<width {
          let to = rows[k] + b[y * width + k]
          if outwards {
            if table[to] == unknown {
              table[to] = next
              found += 1
            }
          } else if table[to] == last {
            table[at] = next
            found += 1
            break
          }
        }
      }
    }
    left -= found
    border = found
  }
  table
}

///|
fn Tables::new() -> Tables {
  let all = FixedArray::makei(18, i => i)
  let p = FixedArray::make(12, 0)
  let q = FixedArray::make(12, 0)
  let twist = move_table(n_twist, all, r => set_twist(r, p), e => {
    for i in 0..<8 {
      q[i] = (p[e.corners[i]] + e.twists[i]) % 3
    }
    twist_of(q)
  })
  let flip = move_table(n_flip, all, r => set_flip(r, p), e => {
    for i in 0..<12 {
      q[i] = (p[e.edges[i]] + e.flips[i]) % 2
    }
    flip_of(q)
  })
  let slice = move_table(n_slice, all, r => set_slice(r, p), e => {
    for i in 0..<12 {
      q[i] = p[e.edges[i]]
    }
    slice_of(q)
  })
  let p = FixedArray::make(8, 0)
  let q = FixedArray::make(8, 0)
  let corner = move_table(n_perm8, all, r => unrank(r, p), e => {
    for i in 0..<8 {
      q[i] = p[e.corners[i]]
    }
    rank(q)
  })
  let edge = move_table(n_perm8, phase2_moves, r => unrank(r, p), e => {
    for i in 0..<8 {
      q[i] = p[e.edges[i]]
    }
    rank(q)
  })
  let p = FixedArray::make(4, 0)
  let q = FixedArray::make(4, 0)
  let four = move_table(n_perm4, phase2_moves, r => unrank(r, p), e => {
    for i in 0..<4 {
      q[i] = p[e.edges[i + 8] - 8]
    }
    rank(q)
  })
  let corner2 = FixedArray::makei(n_perm8 * 10, i => {
    corner[i / 10 * 18 + phase2_moves[i % 10]]
  })
  {
    twist,
    flip,
    slice,
    corner,
    edge,
    four,
    twist_slice: distance_table(twist, slice, n_twist, n_slice, 18),
    flip_slice: distance_table(flip, slice, n_flip, n_slice, 18),
    corner_four: distance_table(corner2, four, n_perm8, n_perm4, 10),
    edge_four: distance_table(edge, four, n_perm8, n_perm4, 10),
  }
}
