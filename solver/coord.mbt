// The search does not work on cubes but on small numbers ("coordinates"), each
// of which describes one property of the cube:
//
//   twist   0..2187   twists of the corners (the last one follows)
//   flip    0..2048   flips of the edges (the last one follows)
//   slice   0..495    which four places hold the edges FR FL BL BR
//   corner  0..40320  which corner is where
//   edge    0..40320  which of the other eight edges is where (phase 2 only)
//   four    0..24     order of FR FL BL BR in the middle layer (phase 2 only)
//
// All of them are 0 for the solved cube.

///|
let n_twist : Int32 = 2187

///|
let n_flip : Int32 = 2048

///|
let n_slice : Int32 = 495

///|
let n_perm8 : Int32 = 40320

///|
let n_perm4 : Int32 = 24

///|
/// Binomial coefficient, for the slice coordinate.
fn choose(n : Int32, k : Int32) -> Int32 {
  if k > n {
    return 0
  }
  for i in 0..<k; r = 1 {
    continue r * (n - i) / (i + 1)
  } nobreak {
    r
  }
}

///|
/// Number of a permutation of `0..<n` in dictionary order.
fn rank(p : FixedArray[Int32]) -> Int32 {
  let n = p.length()
  let mut r = 0
  for i in 0..<n {
    let mut smaller = 0
    for j in (i + 1)..<n {
      if p[j] < p[i] {
        smaller += 1
      }
    }
    r = r * (n - i) + smaller
  }
  r
}

///|
/// The permutation with the given number, written into `p`.
fn unrank(r : Int32, p : FixedArray[Int32]) -> Unit {
  let n = p.length()
  let mut r = r
  p[n - 1] = 0
  for i = n - 2; i >= 0; i = i - 1 {
    let base = n - i
    p[i] = r % base
    r = r / base
    for j in (i + 1)..<n {
      if p[j] >= p[i] {
        p[j] += 1
      }
    }
  }
}

///|
fn twist_of(twists : FixedArray[Int32]) -> Int32 {
  for i in 0..<7; r = 0 {
    continue r * 3 + twists[i]
  } nobreak {
    r
  }
}

///|
fn set_twist(r : Int32, twists : FixedArray[Int32]) -> Unit {
  let mut r = r
  let mut sum = 0
  for i = 6; i >= 0; i = i - 1 {
    twists[i] = r % 3
    sum += r % 3
    r = r / 3
  }
  twists[7] = (3 - sum % 3) % 3
}

///|
fn flip_of(flips : FixedArray[Int32]) -> Int32 {
  for i in 0..<11; r = 0 {
    continue r * 2 + flips[i]
  } nobreak {
    r
  }
}

///|
fn set_flip(r : Int32, flips : FixedArray[Int32]) -> Unit {
  let mut r = r
  let mut sum = 0
  for i = 10; i >= 0; i = i - 1 {
    flips[i] = r % 2
    sum += r % 2
    r = r / 2
  }
  flips[11] = sum % 2
}

///|
/// Numbers the four places that hold a middle layer edge (8..11).
fn slice_of(edges : FixedArray[Int32]) -> Int32 {
  let mut r = 0
  let mut found = 0
  for i = 11; i >= 0; i = i - 1 {
    if edges[i] >= 8 {
      found += 1
      r += choose(11 - i, found)
    }
  }
  r
}

///|
/// Some arrangement of edges with this slice coordinate.
fn set_slice(r : Int32, edges : FixedArray[Int32]) -> Unit {
  let mut r = r
  let mut left = 4
  let mut other = 0
  for i in 0..<12 {
    let c = choose(11 - i, left)
    if left > 0 && r >= c {
      edges[i] = 8 + left - 1
      r -= c
      left -= 1
    } else {
      edges[i] = other
      other += 1
    }
  }
}
