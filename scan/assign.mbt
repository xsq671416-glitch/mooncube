///|
/// Gives every row its own column so that the sum of the costs is as small as
/// possible (Hungarian method with potentials, n^3 steps). The answer lists
/// the column of each row.
fn assign(cost : Array[Array[Double]]) -> Array[Int32] {
  let n = cost.length()
  let huge = 1.0e18
  // row 0 and column 0 are helpers, the real ones start at 1
  let row_offset = Array::make(n + 1, 0.0)
  let column_offset = Array::make(n + 1, 0.0)
  let row_of = Array::make(n + 1, 0)
  let before = Array::make(n + 1, 0)
  for i in 1..<=n {
    row_of[0] = i
    let slack = Array::make(n + 1, huge)
    let used = Array::make(n + 1, false)
    let mut column = 0
    while row_of[column] != 0 {
      used[column] = true
      let row = row_of[column]
      let mut step = huge
      let mut next = 0
      for j in 1..<=n {
        if !used[j] {
          let c = cost[row - 1][j - 1] - row_offset[row] - column_offset[j]
          if c < slack[j] {
            slack[j] = c
            before[j] = column
          }
          if slack[j] < step {
            step = slack[j]
            next = j
          }
        }
      }
      for j in 0..<=n {
        if used[j] {
          row_offset[row_of[j]] += step
          column_offset[j] -= step
        } else {
          slack[j] -= step
        }
      }
      column = next
    }
    while column != 0 {
      row_of[column] = row_of[before[column]]
      column = before[column]
    }
  }
  let out = Array::make(n, 0)
  for j in 1..<=n {
    out[row_of[j] - 1] = j - 1
  }
  out
}
